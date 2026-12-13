Rails.application.config.filter_parameters += [:password]

Rails.application.config.assets.configure do |env|
    env.export_concurrent = false
end

