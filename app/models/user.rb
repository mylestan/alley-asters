class User < ApplicationRecord
  has_secure_password
  has_many :task_completions, dependent: :destroy
  has_many :completed_tasks, through: :task_completions, source: :task
  has_many :task_assignments, dependent: :destroy
  has_many :assigned_tasks, through: :task_assignments, source: :task

  # Reset links last an hour and stop working once the password changes.
  generates_token_for :password_reset, expires_in: 1.hour do
    password_salt.last(10)
  end

  # Confirmation links last 3 days and only work for the email they were sent to.
  generates_token_for :email_confirmation, expires_in: 3.days do
    email
  end

  # A changed email has to be confirmed again.
  before_update :clear_confirmation, if: :will_save_change_to_email?

  validates :email, presence: true, uniqueness: { case_sensitive: false }
  # Names are required when signing up. Older accounts without names still
  # save normally from the profile page and the admin Users section.
  validates :first_name, :last_name, presence: true, on: :signup

  def self.find_by_email(email)
    return if email.blank?
    find_by("LOWER(email) = ?", email.to_s.strip.downcase)
  end

  def display_name
    full = [ first_name, last_name ].compact_blank.join(" ")
    full.presence || email
  end

  def confirmed?
    confirmed_at.present?
  end

  def confirm_email!
    update_column(:confirmed_at, Time.current) unless confirmed?
  end

  # Sends right away: production has no background job worker.
  # Returns false (and logs) if the email could not be sent.
  def send_confirmation_email
    deliver_safely { UserMailer.email_confirmation(self) }
  end

  def send_password_reset_email
    deliver_safely { UserMailer.password_reset(self) }
  end

  private

  def clear_confirmation
    self.confirmed_at = nil unless will_save_change_to_confirmed_at?
  end

  def deliver_safely
    yield.deliver_now
    true
  rescue StandardError => e
    Rails.logger.error("[User] Could not email #{email}: #{e.class}: #{e.message}")
    false
  end
end
