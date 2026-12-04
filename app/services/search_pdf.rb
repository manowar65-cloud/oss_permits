class SearchPdf
  def self.render(title:, headers:, rows:)
    OfficePdf.report(title: title, headers: headers, rows: rows)
  end
end
