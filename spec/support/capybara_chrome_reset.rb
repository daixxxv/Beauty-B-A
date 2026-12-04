# frozen_string_literal: true

require "capybara/selenium/driver"

if Gem.loaded_specs.key?("capybara") &&
   Gem.loaded_specs["capybara"].version == Gem::Version.new("3.40.0") &&
   defined?(Capybara::Selenium::ChromeDriver)
  module CapybaraChromeResetPatch
    def reset!
      super
    rescue Selenium::WebDriver::Error::InvalidArgumentError => e
      raise unless e.message.include?("* is not a valid URL")

      clear_browser_state_fallback
    end

    private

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

  Capybara::Selenium::ChromeDriver.prepend(CapybaraChromeResetPatch)
end
