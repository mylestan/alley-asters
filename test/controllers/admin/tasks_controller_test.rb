require "test_helper"

class Admin::TasksControllerTest < ActionDispatch::IntegrationTest
  include ActionMailer::TestHelper

  setup do
    @admin = User.create!(email: "admin@example.com", password: "secret123", is_admin: true)
    @sam = User.create!(email: "sam@example.com", password: "secret123")
    @kim = User.create!(email: "kim@example.com", password: "secret123")
    @plot_a = Plot.create!(address: "1 First St")
    @plot_b = Plot.create!(address: "2 Second St")
    post admin_login_path, params: { email: @admin.email, password: "secret123" }
  end

  test "creating tasks on several plots sends each assignee one email" do
    assert_emails 2 do
      post create_admin_task_path, params: {
        task: { title: "Weed" },
        plot_ids: [ @plot_a.id, @plot_b.id ],
        assignee_ids: [ @sam.id, @kim.id ]
      }
    end
    assert_equal 2, Task.count
    sam_mail = ActionMailer::Base.deliveries.find { |m| m.to == [ "sam@example.com" ] }
    assert_equal "You've been assigned 2 tasks", sam_mail.subject
  end

  test "assigning yourself sends no email" do
    assert_no_emails do
      post create_admin_task_path, params: { task: { title: "Weed" }, plot_ids: [ @plot_a.id ], assignee_ids: [ @admin.id ] }
    end
  end

  test "editing a task only emails people newly added" do
    task = Task.create!(title: "Weed", plot: @plot_a)
    task.assignees << @sam

    assert_emails 1 do
      patch admin_task_path(task), params: { task: { title: "Weed again" }, assignee_ids: [ @sam.id, @kim.id ] }
    end
    assert_equal [ "kim@example.com" ], ActionMailer::Base.deliveries.last.to

    assert_no_emails do
      patch admin_task_path(task), params: { task: { title: "Weed once more" }, assignee_ids: [ @sam.id, @kim.id ] }
    end
  end

  test "bulk assign sends one email per person and skips existing assignments" do
    t1 = Task.create!(title: "One", plot: @plot_a)
    t2 = Task.create!(title: "Two", plot: @plot_b)
    t1.assignees << @kim

    assert_emails 2 do
      post bulk_admin_tasks_path, params: { bulk_action: "assign", task_ids: [ t1.id, t2.id ], user_ids: [ @sam.id, @kim.id ] }
    end
    kim_mail = ActionMailer::Base.deliveries.find { |m| m.to == [ "kim@example.com" ] }
    assert_equal "You've been assigned: Two", kim_mail.subject
  end

  test "an email failure does not stop the save" do
    TaskMailer.define_singleton_method(:assigned) { |*| raise Net::SMTPAuthenticationError, "bad key" }
    begin
      post create_admin_task_path, params: { task: { title: "Weed" }, plot_ids: [ @plot_a.id ], assignee_ids: [ @sam.id ] }
    ensure
      TaskMailer.singleton_class.remove_method(:assigned)
    end
    assert_redirected_to admin_tasks_path
    assert_equal 1, Task.count
  end

  test "new task form opened from a plot page has that plot ticked" do
    get new_admin_task_path(from_plot: @plot_a.slug)
    assert_response :success
    assert_select "input#plot_#{@plot_a.id}[checked]"
    assert_select "input#plot_#{@plot_b.id}[checked]", count: 0
    assert_select "input[name=from_plot][value=?]", @plot_a.slug
  end

  test "creating a task from a plot page returns to that plot" do
    post create_admin_task_path, params: { task: { title: "Prune" }, plot_ids: [ @plot_a.id ], from_plot: @plot_a.slug }
    assert_redirected_to plot_path(@plot_a)
  end

  test "creating a task from the admin list still returns to the list" do
    post create_admin_task_path, params: { task: { title: "Prune" }, plot_ids: [ @plot_a.id ] }
    assert_redirected_to admin_tasks_path
  end
end
