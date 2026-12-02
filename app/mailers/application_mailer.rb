class ApplicationMailer < ActionMailer::Base
  # Sent from a no-reply address; replies go to MAIL_REPLY_TO (the team inbox) when it is set.
  default from: -> { ENV.fetch("MAIL_FROM", "Alley Asters <no-reply@mail.alleyasters.org>") },
          reply_to: -> { ENV["MAIL_REPLY_TO"].presence }
  layout "mailer"
end
