class User < ApplicationRecord
    API_TOKEN_TTL = 1.hour

    alias_attribute :first_name, :name
    alias_attribute :organization_id, :simplicate_organization_id

    before_validation :issue_api_token, on: :create
    before_validation { self.email = self.class.normalize_email(email) }

    validates :simplicate_organization_id, presence: true
    validates :email,
      presence: true,
      uniqueness: { case_sensitive: false },
      format: { with: URI::MailTo::EMAIL_REGEXP }
    validates :api_token, uniqueness: true, allow_nil: true
    validates :name, presence: true, allow_nil: true

    def api_token_valid?
      api_token.present? && api_token_expires_at&.future?
    end

    def issue_api_token!
      update!(api_token: SecureRandom.hex(32), api_token_expires_at: API_TOKEN_TTL.from_now)
    end

    def revoke_api_token!
      update!(api_token: nil, api_token_expires_at: nil)
    end

    def login_code_valid?(code)
      login_code_digest.present? && login_code_expires_at&.future? &&
        BCrypt::Password.new(login_code_digest).is_password?(code.to_s)
    rescue BCrypt::Errors::InvalidHash
      false
    end

    def consume_login_code!
      update!(login_code_digest: nil, login_code_expires_at: nil)
    end

    def self.normalize_email(email)
      email.to_s.strip.downcase
    end

    private

    def issue_api_token
      self.api_token ||= SecureRandom.hex(32)
      self.api_token_expires_at ||= API_TOKEN_TTL.from_now
    end
end
