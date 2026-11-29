require "yaml"
require "open3"

workflow = YAML.load_file(".github/workflows/publish-deg-v1.0.1.yml")
steps = workflow.fetch("jobs").fetch("publish").fetch("steps")
names = ["Refuse an existing release tag", "Recheck tag and publish tested image"]

mock_commands = <<~'BASH'
  curl() {
    case "$*" in
      *ghcr.io/token*)
        [[ "$*" == *"--user guard-actor:guard-test-credential"* ]] || return 31
        [[ "$TOKEN_RESULT" == ok ]] || return 22
        printf '{"token":"guard-bearer"}'
        ;;
      */manifests/v1.0.0*) printf '%s' "$KNOWN_STATUS" ;;
      */manifests/v1.0.1*) printf '%s' "$TARGET_STATUS" ;;
      *) return 32 ;;
    esac
  }
  jq() { cat >/dev/null; printf 'guard-bearer'; }
  docker() { [[ "$1" != push ]] || printf 'PUSHED\n'; }
  export -f curl jq docker
BASH

names.each do |name|
  script = steps.find { |step| step["name"] == name }.fetch("run")
  [
    ["200", "404", "ok", true],
    ["200", "200", "ok", false],
    ["404", "404", "ok", false],
    ["403", "404", "ok", false],
    ["200", "404", "fail", false]
  ].each do |known, target, token_result, expected|
    env = {
      "GITHUB_ACTOR" => "guard-actor", "GHCR_READ_TOKEN" => "guard-test-credential",
      "IMAGE" => "ghcr.io/example/image", "RELEASE_TAG" => "v1.0.1",
      "KNOWN_STATUS" => known, "TARGET_STATUS" => target, "TOKEN_RESULT" => token_result
    }
    out, err, result = Open3.capture3(env, "bash", "-c", mock_commands + "\n" + script)
    raise "#{name}: unexpected result for #{[known, target, token_result]}: #{err}" unless result.success? == expected
    if name == names.last
      raise "unexpected registry push" unless out.include?("PUSHED") == expected
    end
    raise "credential leaked" if out.include?(env.fetch("GHCR_READ_TOKEN")) || err.include?(env.fetch("GHCR_READ_TOKEN"))
  end
end

puts "Authenticated GHCR guard fails closed on unknown access and existing tags"
