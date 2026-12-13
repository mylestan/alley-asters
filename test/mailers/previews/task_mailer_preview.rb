# Preview at http://localhost:3000/rails/mailers/task_mailer
class TaskMailerPreview < ActionMailer::Preview
  def assigned_one_task
    user = User.first || User.new(email: "someone@example.com", first_name: "Sam")
    TaskMailer.assigned(user, sample_tasks.first(1))
  end

  def assigned_several_tasks
    user = User.first || User.new(email: "someone@example.com", first_name: "Sam")
    TaskMailer.assigned(user, sample_tasks)
  end

  private

  def sample_tasks
    tasks = Task.where(completed_at: nil).includes(:plot).limit(3).to_a
    return tasks if tasks.any?

    plot = Plot.new(address: "123 Example St")
    [
      Task.new(title: "Water the new plantings", plot: plot, due_on: Date.current + 3, description: "Give each plant a good soak."),
      Task.new(title: "Weed the bed", plot: plot)
    ]
  end
end
