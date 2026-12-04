# frozen_string_literal: true

module CapybaraChromeResetPatch
  def reset!
    super
  rescue Selenium::WebDriver::Error::InvalidArgumentError => e
    raise unless chrome_wildcard_origin_error?(e)

    clear_browser_state_fallback
  end

  private

  def chrome_wildcard_origin_error?(error)
    [error.message, error.cause&.message].compact.any? do |msg|
      msg.include?("* is not a valid URL") || msg.include?("clearDataForOrigin")
    end
  end

  def clear_browser_state_fallback
    browser.manage.delete_all_cookies
    execute_script(<<~JS)
      try { window.localStorage.clear(); } catch (e) {}
      try { window.sessionStorage.clear(); } catch (e) {}
    JS
    navigate_to("about:blank")
  rescue StandardError
    # セッション終了後や別コンテキスト時のエラーは握りつぶす
  end
end

if Gem.loaded_specs.key?("capybara") &&
   Gem.loaded_specs["capybara"].version >= Gem::Version.new("3.40.0") &&
   Gem.loaded_specs["capybara"].version < Gem::Version.new("3.41.0")
  patch_chrome_driver = lambda do
    begin
      require "capybara/selenium/driver"
      require "capybara/selenium/driver_specializations/chrome_driver"
    rescue LoadError
      # Capybara 内部パスの差異を許容する
    end

    if defined?(Capybara::Selenium::ChromeDriver) &&
       !Capybara::Selenium::ChromeDriver.ancestors.include?(CapybaraChromeResetPatch)
      Capybara::Selenium::ChromeDriver.prepend(CapybaraChromeResetPatch)
    end
  end

  patch_chrome_driver.call

  RSpec.configure do |config|
    config.before(:suite) { patch_chrome_driver.call }
    config.before(:each, type: :system) { patch_chrome_driver.call }
  end
end
