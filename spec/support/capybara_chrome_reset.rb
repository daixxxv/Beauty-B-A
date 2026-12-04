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

if defined?(Capybara::VERSION) && Gem::Version.new(Capybara::VERSION) == Gem::Version.new("3.40.0")
  apply_capybara_reset_patch = lambda do
    begin
      require "capybara/selenium/driver"
      require "capybara/selenium/driver_specializations/chrome_driver"
    rescue LoadError
      # 内部ファイル構成の差異を許容する
    end

    [
      (Capybara::Selenium::ChromeDriver if defined?(Capybara::Selenium::ChromeDriver)),
      (Capybara::Selenium::Driver if defined?(Capybara::Selenium::Driver))
    ].compact.uniq.each do |klass|
      klass.prepend(CapybaraChromeResetPatch) unless klass.ancestors.include?(CapybaraChromeResetPatch)
    end
  end

  apply_capybara_reset_patch.call

  RSpec.configure do |config|
    config.before(:suite) { apply_capybara_reset_patch.call }
    config.before(:each, type: :system) { apply_capybara_reset_patch.call }
  end
end