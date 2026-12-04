# frozen_string_literal: true

if defined?(Capybara)
  module CapybaraChromeResetSessionsFallback
    def reset_sessions!
      super
    rescue Selenium::WebDriver::Error::InvalidArgumentError => e
      raise unless chrome_wildcard_origin_error?(e)

      clear_sessions_fallback
    end

    private

    def chrome_wildcard_origin_error?(error)
      [error.message, error.cause&.message].compact.any? do |msg|
        msg.include?("* is not a valid URL") || msg.include?("clearDataForOrigin")
      end
    end

    def target_sessions
      if respond_to?(:session_pool) && session_pool.is_a?(Hash)
        session_pool.values
      elsif respond_to?(:current_session)
        [current_session]
      else
        []
      end
    end

    def clear_sessions_fallback
      target_sessions.each do |session|
        next unless session.respond_to?(:driver)

        driver = session.driver
        begin
          if driver.respond_to?(:browser) && driver.browser&.respond_to?(:manage)
            driver.browser.manage.delete_all_cookies
          end
        rescue StandardError
          # Cookie 削除失敗時は続行
        end

        begin
          if session.respond_to?(:execute_script)
            session.execute_script(<<~JS)
              try { window.localStorage.clear(); } catch (e) {}
              try { window.sessionStorage.clear(); } catch (e) {}
            JS
          end
        rescue StandardError
          # ストレージクリア失敗時は続行
        end

        begin
          session.visit("about:blank") if session.respond_to?(:visit)
        rescue StandardError
          # 画面遷移失敗時は続行
        end
      end
    end
  end

  Capybara.singleton_class.prepend(CapybaraChromeResetSessionsFallback)
end
