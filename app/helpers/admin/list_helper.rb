module Admin::ListHelper
  # A table header that sorts by `key`, and flips direction when it is already the sort.
  def sort_header(page, label, key, style: "padding: 8px 0;")
    active = page.sort == key
    dir = active && page.direction == "asc" ? "desc" : "asc"
    query = request.query_parameters.merge(
      page.param(:sort).to_s => key, page.param(:dir).to_s => dir
    ).except(page.param(:page).to_s)
    arrow = active ? (page.direction == "asc" ? " ▲" : " ▼") : ""
    content_tag(:th, style: style, "aria-sort": (active ? (page.direction == "asc" ? "ascending" : "descending") : nil)) do
      link_to("#{label}#{arrow}", "#{request.path}?#{query.to_query}",
        style: "color: inherit; text-decoration: none; white-space: nowrap;")
    end
  end

  def page_url(page, number)
    query = request.query_parameters.merge(page.param(:page).to_s => number)
    "#{request.path}?#{query.to_query}"
  end
end
