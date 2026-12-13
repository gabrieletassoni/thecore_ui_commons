module ThecoreHelper
    # The app's name: the main.app_name setting, else APP_NAME, else "Thecore", an unreadable setting
    # counting as missing (UIC-014, the same chain as RailsAdmin's name, UIRA-039).
    def thecore_app_name
        setting = (ThecoreSettings::Setting.where(ns: :main, key: :app_name).pluck(:raw).first rescue nil)
        setting.presence || ENV["APP_NAME"].presence || "Thecore"
    end

    def bootstrap_class_for(flash_type)
        { success: "alert-success", error: "alert-error", alert: "alert-danger", notice: "alert-info" }[flash_type.to_sym] || flash_type.to_s
    end
    
    def line_break s
        s.gsub("\n", "<br/>")
    end
end