# frozen_string_literal: true

require 'test_helper'

# The translations this gem loads into every host (docs/BEHAVIOUR_INVENTORY.md, seam "Translations").
class TranslationsTest < ActiveSupport::TestCase
  def t(key, locale) = I18n.t(key, locale: locale, raise: true)

  def missing?(key, locale) = !I18n.exists?(key, locale)

  test 'UIC-058 the RailsAdmin settings navigation labels' do
    assert_equal(%w[Settings Advanced Registries Operations],
                 %w[label advanced registries operations].map { |k| t("admin.settings.#{k}", :en) })
    assert_equal(%w[Impostazioni Avanzate Anagrafiche Operatività],
                 %w[label advanced registries operations].map { |k| t("admin.settings.#{k}", :it) })
    %w[admin.actions.charts admin.links admin.tools].each do |key|
      assert missing?(key, :en) && missing?(key, :it), key
    end
  end

  test "UIC-059 the generic invalid message is Rails' own" do
    assert_equal 'is invalid', t('errors.messages.invalid', :en)
    assert_no_match(/caratteri/, t('errors.messages.invalid', :it))

    user = User.new(email: 'bad')
    user.valid?
    assert_not_includes user.errors.full_messages.join, 'Invalid characters'
  end

  test "UIC-060 the settings model's name" do
    assert_equal 'Configurations', I18n.with_locale(:en) { ThecoreSettings::Setting.model_name.human }
    assert_equal 'Configurazioni', I18n.with_locale(:it) { ThecoreSettings::Setting.model_name.human }
    assert missing?('master_data', :en) && missing?('master_data', :it)
    # `settings` is thecore_settings' own tree (settings.namespaces, settings.names): no flat label over it.
    [:en, :it].each { |locale| assert_not_kind_of String, I18n.t('settings', locale: locale, default: {}) }
  end

  test 'UIC-061 no simple_form keys' do
    assert missing?('simple_form', :en)
    assert missing?('simple_form', :it)
  end

  test 'UIC-062 the importer keys stay, keys with no caller are gone' do
    { file_upload: 'Upload description', file_upload_subtitle: 'Additional description',
      please_drag_and_drop_here: 'Drag and Drop',
      run_import: 'Force import', loading: 'Loading', import_success: 'Import Successful!' }.each do |key, text|
      assert_includes t(key, :en), text, key
      assert t(key, :it).present?, key
    end
    %w[advanced contact current_user dashboard devise.omniauth.labels devise.sessions.new.login dont_leve_or_drag_here
       main_records manage sign_out tiered_times].each do |key|
      assert missing?(key, :en) && missing?(key, :it), key
    end
    assert missing?('hello', :it) # the Dummy app's own en.yml has `hello`
  end
end
