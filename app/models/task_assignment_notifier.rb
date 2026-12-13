# Collects newly assigned tasks during a request, then sends each person
# one email listing all of their new tasks.
class TaskAssignmentNotifier
  def initialize(assigned_by: nil)
    @assigned_by = assigned_by
    @tasks_by_user = Hash.new { |h, k| h[k] = [] }
  end

  def add(task, users)
    Array(users).each do |user|
      next if @assigned_by && user.id == @assigned_by.id
      next if user.email.blank?
      @tasks_by_user[user] << task unless @tasks_by_user[user].include?(task)
    end
  end

  # Sends right away: production has no background job worker.
  # A failed email is logged and never undoes the save.
  def deliver
    @tasks_by_user.each do |user, tasks|
      TaskMailer.assigned(user, tasks).deliver_now
    rescue StandardError => e
      Rails.logger.error("[TaskAssignmentNotifier] Could not email #{user.email}: #{e.class}: #{e.message}")
    end
    @tasks_by_user.clear
  end
end
