class User < ApplicationRecord
  has_secure_password
  belongs_to :role, default: -> { Role.find_by!(code: "client") }
  has_many :bookings
  has_many :favorites, dependent: :destroy
  has_many :favorite_venues, through: :favorites, source: :venue

  PHONE_FORMAT = /\A\+?[0-9]+(?: ?\([0-9]{2,5}\)[ -]?[0-9]+)?(?:[ -][0-9]+)*\z/
  PHONE_MAX_LENGTH = 25

  normalizes :phone, with: ->(value) { value.strip.presence }
  validate :phone_format, if: -> { phone.present? }

  before_validation :normalize_email
  before_save :keep_single_administrator, if: -> { admin? && will_save_change_to_role_id? }

  validates :name,
            presence: true,
            length: { minimum: 2, maximum: 60 }

  validates :email,
            presence: true,
            length: { maximum: 254 },
            uniqueness: { case_sensitive: false }

  validate :email_format, if: -> { email.present? }

  validates :password, length: { minimum: 8 }, if: -> { password.present? }

  validates :password_confirmation, presence: true, on: :create
  validates :password_confirmation, presence: true, on: :profile, if: -> { password.present? }

  # Для смены почты или пароля Rails проверяет текущий пароль.
  validates :password_challenge, presence: true, on: :profile,
    if: -> { will_save_change_to_email? || will_save_change_to_password_digest? }

  validate :password_complexity, if: -> { password.present? }

  def client?
    role&.code == "client"
  end

  def admin?
    role&.code == "admin"
  end

  private

  def phone_format
    digits = phone.count("0-9")
    return if phone.length <= PHONE_MAX_LENGTH && digits == 11 && PHONE_FORMAT.match?(phone)

    errors.add(:phone, :invalid)
  end

  def keep_single_administrator
    # Одна блокировка защищает от одновременного создания двух администраторов.
    role.with_lock do
      if role.users.where.not(id: id).exists?
        errors.add(:base, "Администратор уже существует.")
        throw :abort
      end
    end
  end

  def normalize_email
    self.email = email.to_s.strip.downcase
  end

  def email_format
    local_part, domain = email.split("@", 2)
    domain_parts = domain.to_s.split(".", -1)

    return if URI::MailTo::EMAIL_REGEXP.match?(email) &&
              local_part.length >= 2 &&
              domain_parts.length >= 2 &&
              domain_parts.all? { |part| part.length >= 2 } &&
              email.match?(/[a-z]/)

    errors.add(:email, :invalid)
  end

  def password_complexity
    unless password.match?(/[A-Za-z]/) &&
           password.match?(/[0-9]/)
      errors.add(:password, :complexity)
    end
  end
end
