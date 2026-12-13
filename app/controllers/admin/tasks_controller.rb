class Admin::TasksController < ApplicationController
  include AdminAuthenticatable
  layout "admin"
  before_action :require_admin
  before_action :set_task, only: %i[edit update destroy]

  def index
    @tasks = Task.includes(:plot, :completers, :assignees).order(completed_at: :asc, created_at: :desc).to_a
    plot_rank = Plot.by_address.each_with_index.to_h { |plot, i| [ plot.id, i ] }
    title = ->(t) { t.title.to_s.downcase.presence }
    plot = ->(t) { plot_rank[t.plot_id] }

    @open_tasks = SortedPage.new(Task.sort_open(@tasks.reject(&:completed?)), params: params, prefix: "open", columns: {
      "title" => title,
      "plot" => plot,
      "assignee" => ->(t) { t.assignees.map(&:display_name).sort.join(", ").downcase.presence },
      "requested" => ->(t) { t.requested_on },
      "due" => ->(t) { t.due_on }
    })
    @completed_tasks = SortedPage.new(@tasks.select(&:completed?), params: params, prefix: "done", columns: {
      "title" => title,
      "plot" => plot,
      "completed" => ->(t) { t.completed_at },
      "by" => ->(t) { t.completers.map { |u| u.first_name || u.email }.sort.join(", ").downcase.presence }
    })
  end

  def new
    @task = Task.new(requested_on: Date.current)
    @plots = Plot.by_address
    @return_plot = Plot.find_by(slug: params[:from_plot]) if params[:from_plot].present?
    @selected_plot_ids = [ @return_plot.id ] if @return_plot
  end

  def create
    @return_plot = Plot.find_by(slug: params[:from_plot]) if params[:from_plot].present?
    @selected_plot_ids = params[:all_plots] == "1" ? Plot.pluck(:id) : Array(params[:plot_ids]).reject(&:blank?).map(&:to_i)
    @task = Task.new(task_params)

    if @selected_plot_ids.empty?
      @plots = Plot.by_address
      flash.now[:alert] = "Select at least one plot."
      return render :new, status: :unprocessable_entity
    end

    tasks = []
    notifier = TaskAssignmentNotifier.new(assigned_by: current_user)
    Task.transaction do
      Plot.where(id: @selected_plot_ids).find_each do |plot|
        task = Task.new(task_params.merge(plot_id: plot.id))
        task.save!
        sync_tools(task)
        notifier.add(task, sync_assignees(task))
        tasks << task
      end
    end
    notifier.deliver

    notice = tasks.size == 1 ? "Task created." : "Created #{tasks.size} tasks, one for each plot."
    redirect_to(@return_plot ? plot_path(@return_plot) : admin_tasks_path, notice: notice)
  rescue ActiveRecord::RecordInvalid => e
    @plots = Plot.by_address
    flash.now[:alert] = e.record.errors.full_messages.join(", ")
    render :new, status: :unprocessable_entity
  end

  def edit
    @plots = Plot.by_address
  end

  def update
    if @task.update(task_params)
      sync_tools(@task)
      notifier = TaskAssignmentNotifier.new(assigned_by: current_user)
      notifier.add(@task, sync_assignees(@task))
      notifier.deliver
      redirect_to admin_tasks_path, notice: "Task updated."
    else
      @plots = Plot.by_address
      flash.now[:alert] = @task.errors.full_messages.join(", ")
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @task.destroy
    redirect_to admin_tasks_path, notice: "Task deleted."
  end

  BULK_ACTIONS = %w[assign unassign set_due_date complete reopen delete].freeze

  def bulk_update
    tasks = Task.where(id: Array(params[:task_ids]).reject(&:blank?)).includes(:assignees)
    action = params[:bulk_action].to_s

    if tasks.empty?
      return redirect_to tasks_return_path, alert: "Select at least one task first."
    end
    unless BULK_ACTIONS.include?(action)
      return redirect_to tasks_return_path, alert: "Choose an action to apply."
    end

    user_ids = Array(params[:user_ids]).reject(&:blank?).map(&:to_i)
    users = User.where(id: user_ids).to_a

    if action == "assign" && users.empty?
      return redirect_to tasks_return_path, alert: "Choose at least one person to assign."
    end
    if action == "set_due_date" && params[:clear_due_date] != "1" && params[:due_on].blank?
      return redirect_to tasks_return_path, alert: "Choose a due date, or tick \"Clear due date\"."
    end

    count = tasks.size
    notifier = TaskAssignmentNotifier.new(assigned_by: current_user)
    Task.transaction do
      tasks.each do |task|
        case action
        when "assign"
          new_assignees = users.select do |u|
            task.task_assignments.find_or_create_by!(user: u).previously_new_record?
          end
          notifier.add(task, new_assignees) unless task.completed?
        when "unassign"
          task.task_assignments.destroy_all
        when "set_due_date"
          if params[:clear_due_date] == "1"
            task.update!(due_on: nil, due_date_approximate: false)
          else
            task.update!(due_on: params[:due_on], due_date_approximate: params[:due_date_approximate] == "1")
          end
        when "complete"
          attrs = { completed_at: Time.current }
          attrs[:completion_notes] = params[:completion_notes] if params[:completion_notes].present?
          task.update!(attrs)
          (users.presence || task.assignees).each do |u|
            TaskCompletion.find_or_create_by!(task: task, user: u)
          end
        when "reopen"
          task.update!(completed_at: nil)
          task.task_completions.destroy_all
        when "delete"
          task.destroy!
        end
      end
    end
    notifier.deliver

    verb = {
      "assign" => "Assigned", "unassign" => "Unassigned", "set_due_date" => "Updated due date on",
      "complete" => "Marked completed:", "reopen" => "Reopened", "delete" => "Deleted"
    }[action]
    redirect_to tasks_return_path, notice: "#{verb} #{count} #{"task".pluralize(count)}."
  rescue ActiveRecord::RecordInvalid, ActiveRecord::RecordNotDestroyed => e
    redirect_to tasks_return_path, alert: "Nothing was changed: #{e.message}"
  end

  private

  # The list URL the bulk form was submitted from, so sorting and paging survive the action.
  def tasks_return_path
    path = params[:return_to].to_s
    path.match?(%r{\A#{Regexp.escape(admin_tasks_path)}(\?|\z)}) ? path : admin_tasks_path
  end

  def set_task
    @task = Task.find(params[:id])
  end

  def sync_tools(task)
    task.task_tools.destroy_all
    (params[:required_tool_ids] || []).reject(&:blank?).each do |tool_id|
      task.task_tools.create!(tool_id: tool_id, requirement: "required")
    end
    (params[:suggested_tool_ids] || []).reject(&:blank?).each do |tool_id|
      task.task_tools.create!(tool_id: tool_id, requirement: "suggested")
    end
  end

  # Sets the task's assignees from the form and returns the people newly added.
  def sync_assignees(task)
    before = task.assignee_ids
    task.assignee_ids = (params[:assignee_ids] || []).reject(&:blank?)
    added = task.assignee_ids - before
    return [] if added.empty? || task.completed?
    User.where(id: added).to_a
  end

  def task_params
    params.require(:task).permit(:title, :description, :plot_id, :completed_at, :completion_notes,
                                 :requested_on, :due_on, :due_date_approximate)
  end
end
