class TaskMailer < ApplicationMailer
  # Tells a person about one or more tasks they were just assigned.
  def assigned(user, tasks)
    @user = user
    @tasks = Task.sort_open(Array(tasks))
    subject = if @tasks.size == 1
      "You've been assigned: #{@tasks.first.title}"
    else
      "You've been assigned #{@tasks.size} tasks"
    end
    mail to: @user.email, subject: subject
  end
end
