class Task < ApplicationRecord
  belongs_to :plot
  has_many :task_completions, dependent: :destroy
  has_many :completers, through: :task_completions, source: :user
  has_many :task_tools, dependent: :destroy
  has_many :tools, through: :task_tools
  has_many :task_assignments, dependent: :destroy
  has_many :assignees, through: :task_assignments, source: :user

  # Open tasks with a due date come first (soonest first), then the rest, newest first.
  def self.sort_open(tasks)
    tasks.sort_by { |t| [ t.due_on ? 0 : 1, t.due_on&.jd || 0, -t.created_at.to_i ] }
  end

  def completed?
    completed_at.present?
  end

  def due_label
    return nil unless due_on
    "Due #{due_date_approximate? ? "~" : ""}#{due_on.strftime("%b %-d, %Y")}"
  end

  def overdue?
    due_on.present? && !completed? && due_on < Date.current
  end

  def required_tools
    tools.joins(:task_tools).where(task_tools: { requirement: "required" })
  end

  def suggested_tools
    tools.joins(:task_tools).where(task_tools: { requirement: "suggested" })
  end
end
