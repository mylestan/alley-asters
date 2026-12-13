require "test_helper"

class PlotsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @plot = Plot.create!(address: "1 First St")
    @other_plot = Plot.create!(address: "2 Second St")
    @open = Task.create!(title: "Water the asters", plot: @plot)
    @done = Task.create!(title: "Already weeded", plot: @plot, completed_at: Time.current)
    @elsewhere = Task.create!(title: "Other plot job", plot: @other_plot)
    @volunteer = User.create!(email: "vol@example.com", password: "secret123")
    @admin = User.create!(email: "admin@example.com", password: "secret123", is_admin: true)
  end

  test "signed-out visitors see no tasks" do
    get plot_path(@plot)
    assert_response :success
    assert_select "#plot-tasks", count: 0
    assert_no_match "Water the asters", response.body
  end

  test "signed-in volunteers see this plot's open tasks only, without the new task button" do
    post login_path, params: { email: @volunteer.email, password: "secret123" }
    get plot_path(@plot)
    assert_response :success
    assert_select "#plot-tasks .plot-task", count: 1
    assert_match "Water the asters", response.body
    assert_no_match "Already weeded", response.body
    assert_no_match "Other plot job", response.body
    assert_select "a[href=?]", new_admin_task_path(from_plot: @plot.slug), count: 0
  end

  test "an empty plot says there are no open tasks" do
    post login_path, params: { email: @volunteer.email, password: "secret123" }
    @open.update!(completed_at: Time.current)
    get plot_path(@plot)
    assert_match "No open tasks for this plot.", response.body
  end

  test "admins see a new task button for this plot" do
    post login_path, params: { email: @admin.email, password: "secret123" }
    get plot_path(@plot)
    assert_select "a[href=?]", new_admin_task_path(from_plot: @plot.slug), count: 1
  end
end
