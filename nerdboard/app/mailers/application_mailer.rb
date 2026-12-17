class ApplicationMailer < ActionMailer::Base
  default from: ENV.fetch("MAILER_FROM", "dashboard@localhost")
  layout "mailer"
end
