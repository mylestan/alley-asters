require "net/http"

# Cloudflare Turnstile bot check for sign-up.
# Switched off unless both TURNSTILE_SITE_KEY and TURNSTILE_SECRET_KEY are set.
module Turnstile
  VERIFY_URL = URI("https://challenges.cloudflare.com/turnstile/v0/siteverify")
  RESPONSE_PARAM = "cf-turnstile-response".freeze

  def self.site_key
    ENV["TURNSTILE_SITE_KEY"].presence
  end

  def self.secret_key
    ENV["TURNSTILE_SECRET_KEY"].presence
  end

  def self.enabled?
    site_key.present? && secret_key.present?
  end

  # True when the check passes or Turnstile is switched off.
  def self.verify(token, remote_ip = nil)
    return true unless enabled?
    return false if token.blank?

    request = Net::HTTP::Post.new(VERIFY_URL)
    request.set_form_data({ secret: secret_key, response: token, remoteip: remote_ip }.compact)
    response = Net::HTTP.start(VERIFY_URL.host, VERIFY_URL.port, use_ssl: true, open_timeout: 5, read_timeout: 5) do |http|
      http.request(request)
    end
    JSON.parse(response.body)["success"] == true
  rescue StandardError => e
    Rails.logger.warn("Turnstile verification failed: #{e.class}: #{e.message}")
    false
  end
end
