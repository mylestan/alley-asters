require "test_helper"

class TaskMailerTest < ActionMailer::TestCase
  setup do
    @user = User.create!(email: "sam@example.com", first_name: "Sam", password: "secret123")
    @plot = Plot.create!(address: "12 Aster Alley")
  end

  test "one task" do
    task = Task.create!(title: "Water plants", plot: @plot, due_on: Date.new(2026, 12, 10))
    mail = TaskMailer.assigned(@user, [ task ])

    assert_equal [ "sam@example.com" ], mail.to
    assert_equal "You've been assigned: Water plants", mail.subject
    assert_match "12 Aster Alley", mail.text_part.body.to_s
    assert_match "Due Dec 10, 2026", mail.html_part.body.to_s
    assert_match "/tasks", mail.html_part.body.to_s
  end

  test "replies go to MAIL_REPLY_TO when set" do
    task = Task.create!(title: "Water plants", plot: @plot)
    assert_nil TaskMailer.assigned(@user, [ task ]).reply_to

    ENV["MAIL_REPLY_TO"] = "team@example.com"
    assert_equal [ "team@example.com" ], TaskMailer.assigned(@user, [ task ]).reply_to
  ensure
    ENV.delete("MAIL_REPLY_TO")
  end

  test "several tasks" do
    tasks = 2.times.map { |i| Task.create!(title: "Task #{i}", plot: @plot) }
    mail = TaskMailer.assigned(@user, tasks)

    assert_equal "You've been assigned 2 tasks", mail.subject
    assert_match "Task 0", mail.text_part.body.to_s
    assert_match "Task 1", mail.text_part.body.to_s
  end
end
