# frozen_string_literal: true

require 'test_helper'

# The front end shipped to the hosts' asset pipeline (docs/BEHAVIOUR_INVENTORY.md, seam "Assets and
# shared views"). The hosts run Sprockets with sassc-rails, whose production CSS compressor is sassc.
class AssetsTest < ActiveSupport::TestCase
  GEM_ROOT = File.expand_path('..', __dir__)
  PRECOMPILED = %w[
    app_logo.svg logo.svg devise/sessions.css devise/sessions.js thecore_ui_commons.js thecore_ui_commons.css
    thecore_ui_commons/variables.css thecore_ui_commons/swagger.css thecore_ui_commons/swagger.js
  ].freeze

  def asset(name) = Rails.application.assets[name] || flunk("#{name} does not resolve")

  def scss(source)
    SassC::Engine.new(source, syntax: :scss, style: :compressed,
                              load_paths: [File.join(GEM_ROOT, 'app/assets/stylesheets')]).render
  end

  test 'UIC-048 the precompile list, each entry compiling under the production CSS compressor' do
    assert_empty PRECOMPILED - Rails.application.config.assets.precompile
    PRECOMPILED.each { |name| asset(name) }
    PRECOMPILED.grep(/\.css\z/).each do |name|
      SassC::Engine.new(asset(name).to_s, syntax: :scss, style: :compressed).render # raises SassC::SyntaxError
    end
    assert_equal false, Rails.application.assets.export_concurrent
  end

  test 'UIC-049 the shared manifests' do
    js = asset('thecore_ui_commons.js').to_s

    assert_match(%r{\A\s*/\*[\s\S]{0,200}Licensed to the Apache Software Foundation}, js)
    assert_includes js, 'echarts'
    assert_operator js.bytesize, :>, 1_000_000
    assert_equal '', asset('thecore_ui_commons.css').to_s.strip
  end

  test 'UIC-050 the colour variables, each overridable' do
    css = scss("@import 'thecore_ui_commons/variables'; a { color: $primary; b: $body-bg; c: $background; " \
               'd: $shadows; e: $text-highlight; f: $neutral; g: $success; h: $info; i: $warning; j: $danger; ' \
               'k: $link-hover-decoration; }')
    assert_equal 'a{color:#2e5670;b:#fff;c:#f1f1f1;d:#1c3444;e:#fad23c;f:#999;g:#37BC9B;h:#ebebeb;' \
                 'i:#F6BB42;j:#E9573F;k:underline}', css.strip

    assert_equal 'a{color:red}',
                 scss("$primary: red; @import 'thecore_ui_commons/variables'; a { color: $primary; }").strip
    assert_equal '', asset('thecore_ui_commons/variables.css').to_s.strip
  end

  test 'UIC-051 alert placement' do
    css = scss("@import 'thecore_ui_commons/alerts';")

    ['bottom:3.3em !important', 'right:2.5em !important', 'z-index:9999 !important', 'border-radius:2em !important',
     'animation:hideMe 5s 1', 'animation-delay:2s'].each do |rule|
      assert_includes css, rule
    end
    assert_match(/@keyframes hideMe\{0%\{opacity:1\}100%\{opacity:0\}\}/, css)
  end

  test 'UIC-052 default logos' do
    logo = File.binread(File.join(GEM_ROOT, 'app/assets/images/logo.svg'))

    assert_equal 533_498, logo.bytesize
    assert_equal logo, File.binread(File.join(GEM_ROOT, 'app/assets/images/app_logo.svg'))
  end
end
