class PlotsController < ApplicationController
  def show
    @plot = Plot.includes(:photos).find_by!(slug: params[:slug])

    if logged_in?
      @open_tasks = Task.sort_open(
        @plot.tasks.where(completed_at: nil).includes(:assignees, :task_tools, :tools)
      )
    end
  end
end
