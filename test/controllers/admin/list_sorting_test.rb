require "test_helper"

class Admin::ListSortingTest < ActionDispatch::IntegrationTest
  setup do
    @admin = User.create!(email: "admin@example.com", password: "secret123", is_admin: true)
    post admin_login_path, params: { email: @admin.email, password: "secret123" }
  end

  test "plot names link to the public plot page" do
    plot = Plot.create!(address: "10 Elm St")
    get admin_plots_path
    assert_select "a[href=?]", plot_path(plot), text: "10 Elm St"
  end

  test "plots sort by a column and paginate" do
    3.times { |i| Plot.create!(address: "#{i + 1} Oak St", square_footage: (i + 1) * 10) }
    Plot.create!(address: "9 Oak St")

    get admin_plots_path(sort: "square_footage", dir: "desc")
    names = css_select("tbody tr td:first-child a").map { |a| a.text.strip }
    assert_equal [ "3 Oak St", "2 Oak St", "1 Oak St", "9 Oak St" ], names

    55.times { |i| Plot.create!(address: "#{i + 100} Pine St") }
    get admin_plots_path(page: 2)
    assert_select "tbody tr", 9
    assert_select "nav[aria-label=Pages]"
  end

  test "open tasks sort by title and paginate separately from completed" do
    plot = Plot.create!(address: "1 First St")
    %w[Weed Prune Water].each { |t| Task.create!(title: t, plot: plot) }
    Task.create!(title: "Done", plot: plot, completed_at: Time.current)

    get admin_tasks_path(open_sort: "title", open_dir: "asc")
    titles = css_select("table.bulk-table").first.css("tbody tr td:nth-child(2)").map { |td| td.text.strip }
    assert_equal %w[Prune Water Weed], titles

    52.times { |i| Task.create!(title: "Extra #{i}", plot: plot) }
    get admin_tasks_path(open_page: 2)
    assert_select "table.bulk-table", 2
    assert_equal 5, css_select("table.bulk-table").first.css("tbody tr").size
  end

  test "bulk actions return to the same page and sort" do
    plot = Plot.create!(address: "1 First St")
    task = Task.create!(title: "Weed", plot: plot)
    back = admin_tasks_path(open_sort: "due", open_dir: "desc")
    post bulk_admin_tasks_path, params: { task_ids: [ task.id ], bulk_action: "complete", return_to: back }
    assert_redirected_to back

    post bulk_admin_tasks_path, params: { task_ids: [ task.id ], bulk_action: "reopen", return_to: "https://evil.example/" }
    assert_redirected_to admin_tasks_path
  end
end
