class User < ApplicationRecord
  has_secure_password
  has_many :task_completions, dependent: :destroy
  has_many :completed_tasks, through: :task_completions, source: :task
  has_many :task_assignments, dependent: :destroy
  has_many :assigned_tasks, through: :task_assignments, source: :task

  def display_name
    full = [ first_name, last_name ].compact_blank.join(" ")
    full.presence || email
  end

  validates :email, presence: true, uniqueness: { case_sensitive: false }
end
