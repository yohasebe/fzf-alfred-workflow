#!/usr/bin/env ruby
# frozen_string_literal: true

# Build the distribution bundle from an explicit allowlist.
#
#   ruby scripts/pack_workflow.rb            # check only
#   ruby scripts/pack_workflow.rb --write    # check, then write the bundle
#
# Why not Alfred's GUI export: it puts everything in the workflow directory
# except prefs.plist into the zip. Anything a run leaves behind ships. That is
# how microphone recordings, a log of local file paths, `tags`, and
# `info.plist.bak` reached published bundles across four repositories in
# September 2026. "Look at the folder before exporting" is not a control.
#
# The check runs in BOTH directions, and either one failing stops the build:
#
#   listed but missing  -> we would ship an incomplete workflow
#   present but unknown -> we would ship something nobody decided to ship
#
# One direction is not enough. A sibling workflow shipped 54 files with its
# icon.png deleted and no error, because a workflow without an icon installs
# fine and nothing complained.
#
# Fixed content is listed by name. Only the places where Alfred generates the
# names are matched by pattern: it writes `<object-uid>.png` beside the
# workflow when a node is given an icon, so "every png at the root" would be
# the wrong rule.

require "fileutils"
require "json"
require "set"
require "tmpdir"
require "zlib"

# The installed workflow folder has to be supplied. It is deliberately not
# defaulted here: the path would say which sync folder its author keeps Alfred's
# preferences in and which installed copy of the workflow is theirs, and neither
# belongs in a public repository. Set it in the shell, or in a gitignored .envrc.
WF = ENV["ALFRED_WORKFLOW_DIR"].to_s
if WF.empty?
  warn <<~USAGE
    ALFRED_WORKFLOW_DIR is not set, and there is no default.

      export ALFRED_WORKFLOW_DIR=".../Alfred.alfredpreferences/workflows/user.workflow.<uid>"
      ruby scripts/pack_workflow.rb [--write]

    To find the folder: right-click the workflow in Alfred and choose
    "Open in Finder".
  USAGE
  exit 2
end
unless File.directory?(WF)
  warn "ALFRED_WORKFLOW_DIR is not a directory: #{WF}"
  exit 2
end

REPO = File.expand_path("..", __dir__)
BUNDLE = File.join(REPO, "fzf-alfred-workfow.alfredworkflow")

# --- the allowlist ----------------------------------------------------------

# Everything this workflow ships that has a fixed name. The search logic lives
# inside info.plist as embedded scripts, so there are no loose script files.
NAMED = %w[info.plist icon.png icon-mini.png].freeze

# Alfred generates these names; they cannot be listed.
OBJECT_ICON = /\A([0-9A-Fa-f]{8}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{12})\.png\z/.freeze

# The uids of the objects in the workflow, as plutil reads them. An icon named
# after a uid that is not among them belongs to a node that no longer exists.
def object_uids(workflow_dir)
  plist = File.join(workflow_dir, "info.plist")
  return Set.new unless File.exist?(plist)

  json = IO.popen(["plutil", "-convert", "json", "-o", "-", plist], err: File::NULL, &:read)
  JSON.parse(json).fetch("objects", []).map { |o| o["uid"].to_s.upcase }.to_set
rescue JSON::ParserError
  Set.new
end

# Deliberately never shipped. Named so that finding one is not a surprise.
EXCLUDED = ["prefs.plist"].freeze

# --- gather -----------------------------------------------------------------

on_disk = Dir.glob("#{WF}/**/*", File::FNM_DOTMATCH)
          .select { |p| File.file?(p) }
          .map { |p| p.sub("#{WF}/", "") }
          .sort

uids = object_uids(WF)
allowed = on_disk.select do |f|
  NAMED.include?(f) || (f =~ OBJECT_ICON && uids.include?(Regexp.last_match(1).upcase))
end
excluded = on_disk.select { |f| EXCLUDED.include?(f) }
unknown  = on_disk - allowed - excluded
missing  = NAMED - on_disk

puts "workflow folder: #{on_disk.length} files"
puts "  to ship:  #{allowed.length}"
puts "  excluded: #{excluded.length} #{excluded.inspect}"
puts

problems = false

unless missing.empty?
  puts "LISTED BUT MISSING (#{missing.length}) - the bundle would be incomplete:"
  missing.each { |f| puts "  #{f}" }
  puts
  problems = true
end

unless unknown.empty?
  puts "PRESENT BUT UNKNOWN (#{unknown.length}) - nobody decided to ship these:"
  unknown.each { |f| puts "  #{f}" }
  puts "  Either delete them from the workflow folder, or add them to the"
  puts "  allowlist in this script if they genuinely belong in the release."
  puts
  problems = true
end

# The folder is what gets zipped, but source/ is what was reviewed. The two have
# to hold the same files with the same bytes, and source/ has to be committed,
# so that the bundle is the tracked source and nothing else.
tracked = IO.popen(["git", "-C", REPO, "ls-files", "-z", "--", "source"], err: File::NULL, &:read)
            .split("\0").map { |p| p.sub(%r{\Asource/}, "") }
git_ok = $?.success?
dirty = IO.popen(["git", "-C", REPO, "status", "--porcelain", "--", "source"], err: File::NULL, &:read)
git_ok &&= $?.success?

if !git_ok
  puts "CANNOT READ source/ FROM GIT - the bundle cannot be compared with the tracked source."
  puts
  problems = true
else
  unless dirty.empty?
    puts "UNCOMMITTED CHANGES under source/ - commit them before building:"
    dirty.each_line { |l| puts "  #{l.chomp}" }
    puts
    problems = true
  end

  untracked = allowed - tracked
  unless untracked.empty?
    puts "IN THE FOLDER BUT NOT TRACKED IN source/ (#{untracked.length}):"
    untracked.each { |f| puts "  #{f}" }
    puts
    problems = true
  end

  unshipped = tracked - allowed
  unless unshipped.empty?
    puts "TRACKED IN source/ BUT NOT SHIPPED (#{unshipped.length}):"
    unshipped.each { |f| puts "  #{f}" }
    puts
    problems = true
  end

  differing = (allowed & tracked).reject do |f|
    source = File.join(REPO, "source", f)
    File.file?(source) && File.binread(source) == File.binread(File.join(WF, f))
  end
  unless differing.empty?
    puts "DIFFERS FROM source/ (#{differing.length}) - copy one over the other, then commit:"
    differing.each { |f| puts "  #{f}" }
    puts
    problems = true
  end
end

# A last look inside, independent of the lists above.
suspicious = allowed.select do |f|
  f =~ /\.(log|mp3|wav|m4a|webm|bak|orig|tmp)\z/i || f =~ %r{(\A|/)(tags|\.DS_Store|data\.json)\z}
end
unless suspicious.empty?
  puts "ALLOWLISTED BUT SUSPICIOUS (#{suspicious.length}): #{suspicious.inspect}"
  problems = true
end

# An image can carry more than its pixels: a comment, the name of the program
# and the machine that made it, a location, or anything at all appended after
# the end. A PNG ships only when it is well formed and made of nothing but the
# chunks that describe how to draw it.
PNG_SIGNATURE = "\x89PNG\r\n\x1a\n".b.freeze
PNG_CHUNKS = %w[IHDR PLTE IDAT IEND tRNS sRGB gAMA cHRM sBIT bKGD pHYs iCCP].freeze

# Returns [reason it cannot ship, or nil; text held in compressed chunks].
def read_png(path)
  data = File.binread(path)
  return ["not a PNG", ""] unless data.start_with?(PNG_SIGNATURE)

  pos = PNG_SIGNATURE.bytesize
  inside = +"".b
  loop do
    return ["truncated", ""] if pos + 12 > data.bytesize

    length = data[pos, 4].unpack1("N")
    type = data[pos + 4, 4]
    return ["truncated", ""] if pos + 12 + length > data.bytesize

    body = data[pos + 8, length]
    return ["damaged #{type.inspect} chunk", ""] unless Zlib.crc32(type + body) == data[pos + 8 + length, 4].unpack1("N")
    return ["carries a #{type.inspect} chunk", ""] unless PNG_CHUNKS.include?(type)

    if type == "iCCP"
      # A colour profile is compressed, and names itself in two-byte characters.
      profile = Zlib::Inflate.inflate(body.split("\0".b, 2)[1].to_s[1..].to_s)
      inside << profile << profile.delete("\0")
    end
    pos += 12 + length
    break if type == "IEND"
  end
  return ["has data after the end of the image", ""] unless pos == data.bytesize

  [nil, inside]
rescue Zlib::Error
  ["has an unreadable colour profile", ""]
end

# What the content checks below read: every byte of every file, and for an
# image the text its compressed chunks hold as well.
bodies = {}
unfit = {}
allowed.each do |f|
  bodies[f] = File.binread(File.join(WF, f))
  next unless f =~ /\.png\z/i

  reason, inside = read_png(File.join(WF, f))
  unfit[f] = reason if reason
  bodies[f] += inside
end
unless unfit.empty?
  puts "IMAGES THAT HOLD MORE THAN AN IMAGE (#{unfit.length}):"
  unfit.each { |f, reason| puts "  #{f}: #{reason}" }
  puts "  Save the image again without metadata. Only these chunks are accepted:"
  puts "  #{PNG_CHUNKS.join(' ')}"
  puts
  problems = true
end

# Alfred's export excludes exactly one name, prefs.plist. That is a denylist of
# length one: a second file holding a key would ship. An allowlist already
# refuses anything unrecognised, but the files we *do* ship are worth reading -
# a key pasted into a script would pass every check above.
SECRETS = /sk-[A-Za-z0-9_-]{16,}|ghp_[A-Za-z0-9]{20,}|github_pat_|BEGIN (RSA |OPENSSH )?PRIVATE KEY|xox[baprs]-/.freeze
leaking = allowed.select { |f| bodies[f] =~ SECRETS }
unless leaking.empty?
  puts "SECRET-SHAPED STRINGS in files we would ship (#{leaking.length}):"
  leaking.each { |f| puts "  #{f}" }
  problems = true
end

# And the local-environment traces that should not travel either.
traces = allowed.select { |f| bodies[f] =~ %r{/Users/[a-z]}i }
unless traces.empty?
  puts "ABSOLUTE HOME PATHS in files we would ship (#{traces.length}): #{traces.inspect}"
  problems = true
end

# This workflow is a file search, so the thing most likely to leak from it is
# the user's own past queries: folder names, course names, the names of people.
# They live in the workflow's data directory, and one pasted into a comment
# while debugging would ship.
#
# The terms are read from that file at build time and are never written
# anywhere. They are private search history and must not enter this repository,
# which is why this check cannot be a list of words kept in the script.
# The two scripts are matched differently, because the languages differ in what
# a short string tells you about its author.
#
#   Japanese  whole queries and their individual words, as substrings. The
#             script has no word separator, so a boundary match is meaningless,
#             and a two-character word is already a name or a specific noun.
#
#   ASCII     whole queries only, on word boundaries. An English word out of a
#             query is usually an ordinary word - matching "forms" or "change"
#             as a substring flags this workflow's own English comments, where
#             they sit inside "both forms" and "unchanged". The query as typed
#             is what identifies someone; one common word out of it does not.
#             For the same reason a query typed as one lower-case dictionary
#             word is left out. A name or a code name is not in the dictionary,
#             and a query typed with a capital is taken as a name whatever the
#             dictionary says; both stay in.
DICTIONARY = "/usr/share/dict/words"

def search_terms(workflow_dir)
  plist = File.join(workflow_dir, "info.plist")
  return [nil, nil, "info.plist is missing"] unless File.exist?(plist)

  bundle_id = File.read(plist)[%r{<key>bundleid</key>\s*<string>([^<]+)</string>}m, 1]
  return [nil, nil, "no bundle id in info.plist"] unless bundle_id

  dir = File.expand_path("~/Library/Application Support/Alfred/Workflow Data/#{bundle_id}")
  files = Dir["#{dir}/fzf-search-history.txt*"]
  return [nil, nil, "no search history on this machine"] if files.empty?

  queries = files.flat_map { |f| File.readlines(f) }
                 .map { |l| l.split("|", 2)[1] }.compact.map(&:strip).reject(&:empty?).uniq

  # The workflow's own identity strings are in info.plist by design. Searching
  # for one of them puts it in the history too, and it would then match for the
  # wrong reason, on every build, for ever.
  identity = File.read(plist).scan(%r{<string>([^<]*(?:com\.[a-z0-9.-]+|https?://[^<]+)[^<]*)</string>}i).flatten.join(" ")

  japanese = (queries + queries.flat_map { |q| q.split(/\s+/) }).uniq
             .reject(&:ascii_only?).select { |t| t.length >= 2 }
  # Only the lower-case entries, compared with the query exactly as typed.
  common = File.exist?(DICTIONARY) ? File.readlines(DICTIONARY, chomp: true).grep(/\A[a-z]+\z/).to_set : Set.new
  ordinary, ascii = queries.select { |q| q.ascii_only? && q.length >= 6 }
                           .reject { |t| identity.include?(t) }
                           .partition { |t| common.include?(t) }
  [japanese, ascii, nil, ordinary.length]
end

def past_query?(body, japanese, ascii)
  japanese.any? { |t| body.include?(t.b) } ||
    ascii.any? { |t| body =~ /(?<!\w)#{Regexp.escape(t)}(?!\w)/i }
end

japanese, ascii, why_not, left_out = search_terms(WF)
if japanese.nil?
  puts "SEARCH-HISTORY CHECK SKIPPED: #{why_not}"
  puts "  Run this on the machine that uses the workflow to get the check."
else
  puts "search-history check: #{japanese.length} + #{ascii.length} terms, #{left_out} one-word dictionary queries left out"
  puts
  found = allowed.select { |f| past_query?(bodies[f], japanese, ascii) }
  unless found.empty?
    # The matching term is not printed: it is the thing being protected.
    puts "PAST SEARCH QUERIES in files we would ship (#{found.length}): #{found.inspect}"
    problems = true
  end
end

if problems
  puts "Refusing to build."
  exit 1
end

puts "Allowlist, folder and source/ agree."

exit 0 unless ARGV.include?("--write")

# --- build ------------------------------------------------------------------

tmp = File.join(Dir.tmpdir, "pack-#{Process.pid}.zip")
File.delete(tmp) if File.exist?(tmp)
# Alfred's own export writes a directory entry for each directory it ships.
# Extractors do not need them, but matching the structure of the artefact
# Alfred produces keeps this bundle from being the odd one out.
dirs = allowed.map { |f| File.dirname(f) }
              .reject { |d| d == "." }
              .flat_map { |d| d.split("/").each_with_object([]) { |part, acc| acc << (acc.empty? ? part : "#{acc.last}/#{part}") } }
              .uniq.sort.map { |d| "#{d}/" }

Dir.chdir(WF) do
  # -X drops extra attributes so the zip is reproducible between machines.
  args = ["zip", "-X", "-q", tmp] + dirs + allowed
  system(*args) or abort "zip failed"
end

# Verify what was actually written, rather than trusting the command.
written = `unzip -Z1 "#{tmp}"`.lines.map(&:chomp).reject(&:empty?).sort
if written != (dirs + allowed).sort
  puts "the zip does not contain what we asked for:"
  puts "  only in zip:    #{(written - dirs - allowed).inspect}"
  puts "  missing in zip: #{((dirs + allowed) - written).inspect}"
  File.delete(tmp)
  exit 1
end

Dir.mktmpdir do |dir|
  system("unzip", "-q", "-o", tmp, "-d", dir, out: File::NULL) or abort "unzip failed"
  differing = allowed.reject do |f|
    File.binread(File.join(WF, f)) == File.binread(File.join(dir, f))
  end
  unless differing.empty?
    puts "content differs from the folder: #{differing.inspect}"
    File.delete(tmp)
    exit 1
  end
end

FileUtils.mv(tmp, BUNDLE)
puts "wrote #{BUNDLE} (#{allowed.length} entries, #{File.size(BUNDLE)} bytes)"
