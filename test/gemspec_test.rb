require "minitest/autorun"
require "rubygems"

# What the published gem declares, read from the gemspec as `gem build` does (no Rails boot).
class GemspecTest < Minitest::Test
  SPEC = Dir.chdir(File.expand_path("..", __dir__)) { Gem::Specification.load("thecore_ui_commons.gemspec") }

  # The ATOM CI line's Rails line (thecore ADR 0012) and the MIT licence every thecore_* ATOM
  # declares (thecore ADR 0015, thecore_ui_commons#8).
  def test_rails_8_1_only_and_the_mit_licence_with_its_file
    rails = SPEC.runtime_dependencies.find { |d| d.name == "rails" }
    assert rails, "rails is a runtime dependency"
    assert rails.requirement.satisfied_by?(Gem::Version.new("8.1.0"))
    refute rails.requirement.satisfied_by?(Gem::Version.new("8.0.4"))
    refute rails.requirement.satisfied_by?(Gem::Version.new("8.2.0"))
    assert_equal ["MIT"], SPEC.licenses
    assert_includes SPEC.files, "LICENSE"
  end

  def test_UIC_068_the_dependency_closure # rubocop:disable Naming/MethodName -- test names start with the entry id
    expected = {
      "rails" => [">= 8.1", "< 8.2"], "thecore_backend_commons" => ["~> 3.0"],
      "thecore_auth_commons" => ["~> 3.7", ">= 3.7.1"], "omniauth-rails_csrf_protection" => ["~> 2.0"],
      "rails_charts" => ["~> 1.0"]
    }
    actual = SPEC.runtime_dependencies.to_h { |d| [d.name, d.requirement.to_s.split(", ").sort] }

    assert_equal expected.transform_values(&:sort), actual
  end

  def test_UIC_068_ruby_metadata_and_files # rubocop:disable Naming/MethodName -- test names start with the entry id
    assert_equal Gem::Requirement.new(">= 3.3"), SPEC.required_ruby_version
    assert_equal "https://github.com/gabrieletassoni/thecore_ui_commons/blob/release/3/CHANGELOG.md",
                 SPEC.metadata["changelog_uri"]
    assert_includes SPEC.files, "vendor/swagger-ui/swagger-ui-bundle.js"
  end
end
