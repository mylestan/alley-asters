class ApplicationMailer < ActionMailer::Base
  default from: -> { ENV.fetch("MAIL_FROM", "Alley Asters <tasks@mail.alleyasters.org>") }
  layout "mailer"
end
