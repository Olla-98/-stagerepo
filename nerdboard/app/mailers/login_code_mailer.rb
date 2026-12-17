class LoginCodeMailer < ApplicationMailer
  def code
    @code = params[:code]
    mail(to: params[:email], subject: "Je inlogcode voor het dashboard")
  end
end
