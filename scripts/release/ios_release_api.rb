# GitHub API calls for the iOS release PR flow.
#
# Usage: ruby ios_release_api.rb <command> <args>
#   state <version>                          new | pending | released
#   create-draft <version> <notes> <zip>     (re)create the draft release with the zip
#   open-pr <version> <title> <body-file>    open the release/v<version> PR (once)
#   merged-sha <version>                     merge commit of the merged PR
#   verify <version> <sha>                   Package.swift at <sha> matches the asset
#   publish <version> <sha>                  tag <sha> as v<version> and publish the draft
#
# Env: GH_API_TOKEN, IOS_REPO (owner/name).

require 'digest'
require 'json'
require 'net/http'
require 'uri'

IOS_REPO = ENV.fetch('IOS_REPO', 'twilio/twilio-verify-passkeys-ios')
BASE_BRANCH = 'main'
ASSET_NAME = 'TwilioPasskeysAuthentication.xcframework.zip'
TOKEN = ENV['GH_API_TOKEN'].to_s
AUTH_HOSTS = %w[api.github.com uploads.github.com].freeze

class ReleaseError < StandardError; end

def http(method, url, body: nil, headers: {})
  uri = URI(url)
  req = Net::HTTP.const_get(method.to_s.capitalize).new(uri)
  req['Accept'] = 'application/vnd.github+json'
  req['Authorization'] = "Bearer #{TOKEN}" if !TOKEN.empty? && AUTH_HOSTS.include?(uri.host)
  headers.each { |k, v| req[k] = v }
  req.body = body if body
  Net::HTTP.start(uri.host, uri.port, use_ssl: true, read_timeout: 300) { |h| h.request(req) }
end

def api(method, path, body: nil, headers: {})
  payload = body.is_a?(Hash) ? JSON.generate(body) : body
  http(method, "https://api.github.com#{path}", body: payload, headers: headers)
end

def expect!(res, *codes)
  return res if codes.include?(res.code.to_i)

  raise ReleaseError, "GitHub API returned #{res.code}: #{res.body.to_s[0, 500]}"
end

def owner
  IOS_REPO.split('/').first
end

def tag_for(version)
  "v#{version}"
end

def branch_for(version)
  "release/v#{version}"
end

def find_release(version)
  (1..5).each do |page|
    res = expect!(api(:get, "/repos/#{IOS_REPO}/releases?per_page=100&page=#{page}"), 200)
    list = JSON.parse(res.body)
    hit = list.find { |r| r['tag_name'] == tag_for(version) }
    return hit if hit
    break if list.size < 100
  end
  nil
end

def tag_sha(version)
  res = api(:get, "/repos/#{IOS_REPO}/git/ref/tags/#{tag_for(version)}")
  return nil if res.code.to_i == 404

  expect!(res, 200)
  JSON.parse(res.body).dig('object', 'sha')
end

def find_pr(version)
  head = URI.encode_www_form_component("#{owner}:#{branch_for(version)}")
  res = expect!(api(:get, "/repos/#{IOS_REPO}/pulls?head=#{head}&state=all&per_page=1"), 200)
  JSON.parse(res.body).first
end

def state(version)
  release = find_release(version)
  return 'released' if tag_sha(version) || (release && !release['draft'])

  pr = find_pr(version)
  return 'new' if pr.nil? # a leftover draft without a PR is replaced by create-draft

  if pr['state'] == 'closed' && pr['merged_at'].nil?
    raise ReleaseError, "PR ##{pr['number']} (#{branch_for(version)}) was closed without merging. " \
                        "Delete that branch and the draft release #{tag_for(version)}, then run the release again."
  end
  unless release
    raise ReleaseError, "PR ##{pr['number']} exists but the draft release #{tag_for(version)} is missing. " \
                        'Close the PR, delete the branch, then run the release again.'
  end
  'pending'
end

def create_draft(version, notes_file, zip)
  existing = find_release(version)
  if existing
    raise ReleaseError, "#{tag_for(version)} is already published" unless existing['draft']

    expect!(api(:delete, "/repos/#{IOS_REPO}/releases/#{existing['id']}"), 204)
  end

  res = expect!(api(:post, "/repos/#{IOS_REPO}/releases", body: {
    tag_name: tag_for(version), target_commitish: BASE_BRANCH, name: "TwilioPasskeysAuthentication #{tag_for(version)}",
    body: File.read(notes_file), draft: true, prerelease: false
  }), 201)
  release = JSON.parse(res.body)

  upload = "https://uploads.github.com/repos/#{IOS_REPO}/releases/#{release['id']}/assets?name=#{ASSET_NAME}"
  res = expect!(http(:post, upload, body: File.binread(zip), headers: { 'Content-Type' => 'application/zip' }), 201)
  digest = Digest::SHA256.file(zip).hexdigest
  remote = JSON.parse(res.body)['digest'].to_s.sub('sha256:', '')
  raise ReleaseError, "Uploaded asset digest #{remote} != local #{digest}" if !remote.empty? && remote != digest

  puts "Draft release #{tag_for(version)} created with #{ASSET_NAME} (sha256 #{digest})"
end

def open_pr(version, title, body_file)
  if (pr = find_pr(version))
    puts "PR ##{pr['number']} already exists: #{pr['html_url']}"
    return
  end
  res = expect!(api(:post, "/repos/#{IOS_REPO}/pulls", body: {
    title: title, head: branch_for(version), base: BASE_BRANCH, body: File.read(body_file)
  }), 201)
  puts "Opened PR: #{JSON.parse(res.body)['html_url']}"
end

def merged_sha(version)
  pr = find_pr(version)
  raise ReleaseError, "No PR found for #{branch_for(version)}" unless pr
  raise ReleaseError, "PR ##{pr['number']} isn't merged yet: #{pr['html_url']}" if pr['merged_at'].nil?

  pr['merge_commit_sha']
end

def download_asset(asset_id)
  res = api(:get, "/repos/#{IOS_REPO}/releases/assets/#{asset_id}", headers: { 'Accept' => 'application/octet-stream' })
  5.times do
    break unless res.is_a?(Net::HTTPRedirection)

    res = http(:get, res['location'], headers: { 'Accept' => '*/*' }) # storage host: no auth header is sent
  end
  expect!(res, 200).body
end

def verify(version, sha)
  release = find_release(version) or raise ReleaseError, "No release #{tag_for(version)} found"
  asset = release['assets'].find { |a| a['name'] == ASSET_NAME } or raise ReleaseError, "Release has no #{ASSET_NAME}"
  asset_sha = Digest::SHA256.hexdigest(download_asset(asset['id']))

  package = expect!(api(:get, "/repos/#{IOS_REPO}/contents/Package.swift?ref=#{sha}",
                        headers: { 'Accept' => 'application/vnd.github.raw+json' }), 200).body
  url = package[/url:\s*"([^"]+)"/, 1]
  checksum = package[/checksum:\s*"([0-9a-fA-F]+)"/, 1]
  expected_url = "https://github.com/#{IOS_REPO}/releases/download/#{tag_for(version)}/#{ASSET_NAME}"

  raise ReleaseError, "Package.swift url is #{url.inspect}, expected #{expected_url}" if url != expected_url
  raise ReleaseError, "Package.swift checksum #{checksum.inspect} != asset sha256 #{asset_sha}" if checksum != asset_sha

  status = JSON.parse(expect!(api(:get, "/repos/#{IOS_REPO}/compare/#{BASE_BRANCH}...#{sha}"), 200).body)['status']
  raise ReleaseError, "#{sha} isn't on #{BASE_BRANCH} (compare status: #{status})" unless %w[behind identical].include?(status)

  puts "OK: Package.swift at #{sha} matches #{ASSET_NAME} (sha256 #{asset_sha})"
end

def publish(version, sha)
  existing = tag_sha(version)
  if existing && existing != sha
    raise ReleaseError, "#{tag_for(version)} already exists at #{existing}, not the merge commit #{sha}"
  end

  unless existing
    expect!(api(:post, "/repos/#{IOS_REPO}/git/refs", body: { ref: "refs/tags/#{tag_for(version)}", sha: sha }), 201)
    puts "Tagged #{tag_for(version)} at #{sha}"
  end

  release = find_release(version) or raise ReleaseError, "No release #{tag_for(version)} found"
  if release['draft']
    expect!(api(:patch, "/repos/#{IOS_REPO}/releases/#{release['id']}",
                body: { draft: false, tag_name: tag_for(version), make_latest: 'true' }), 200)
  end
  puts "Published #{release['html_url']}"
end

def need(args, count)
  raise ReleaseError, "Expected #{count} argument(s), got #{args.size}" if args.size < count

  args.first(count)
end

if $PROGRAM_NAME == __FILE__
  begin
    command, *args = ARGV
    case command
    when 'state' then puts state(*need(args, 1))
    when 'create-draft' then create_draft(*need(args, 3))
    when 'open-pr' then open_pr(*need(args, 3))
    when 'merged-sha' then puts merged_sha(*need(args, 1))
    when 'verify' then verify(*need(args, 2))
    when 'publish' then publish(*need(args, 2))
    else
      warn "Usage: ruby #{$PROGRAM_NAME} state|create-draft|open-pr|merged-sha|verify|publish <args>"
      exit 1
    end
  rescue ReleaseError => e
    warn "❌ #{e.message}"
    exit 1
  end
end
