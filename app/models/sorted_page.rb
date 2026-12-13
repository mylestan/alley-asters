# Sorts and paginates an in-memory list for the admin tables.
# Rows whose sort value is nil always go last, whichever direction is chosen.
class SortedPage
  PER_PAGE = 50

  attr_reader :records, :page, :per_page, :total_pages, :total, :sort, :direction, :prefix

  # columns: { "key" => ->(record) { sort value } }. The first key is the default.
  # prefix: lets two tables on one page keep separate sort and page params.
  def initialize(records, params:, columns:, default_sort: nil, default_direction: "asc", prefix: nil, per_page: PER_PAGE)
    @prefix = prefix
    @per_page = per_page
    @sort = columns.key?(params[param(:sort)].to_s) ? params[param(:sort)].to_s : default_sort
    @direction = %w[asc desc].include?(params[param(:dir)].to_s) ? params[param(:dir)].to_s : default_direction

    sorted = @sort ? sort_records(records.to_a, columns.fetch(@sort)) : records.to_a
    @total = sorted.size
    @total_pages = [ (@total.to_f / per_page).ceil, 1 ].max
    @page = params[param(:page)].to_i.clamp(1, @total_pages)
    @records = sorted.slice((@page - 1) * per_page, per_page) || []
  end

  def param(name)
    prefix ? :"#{prefix}_#{name}" : name
  end

  def any? = @records.any?
  def each(&) = @records.each(&)

  private

  def sort_records(records, key)
    with_values = records.each_with_index.map { |r, i| [ key.call(r), i, r ] }
    present, missing = with_values.partition { |v, _, _| !v.nil? }
    # The original index keeps ties in their incoming order in both directions.
    present.sort! do |a, b|
      cmp = @direction == "desc" ? b[0] <=> a[0] : a[0] <=> b[0]
      cmp.zero? ? a[1] <=> b[1] : cmp
    end
    (present + missing).map(&:last)
  end
end
