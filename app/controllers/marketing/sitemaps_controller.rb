# frozen_string_literal: true

module Marketing
  class SitemapsController < ApplicationController
    def show
      paths = [
        "/",
        "/solutions",
        *Marketing::SolutionCatalogue.slugs.map { |slug| "/solutions/#{slug}" },
        "/products",
        *Marketing::ProductCatalogue.slugs.map { |slug| "/products/#{slug}" },
        "/for-schools",
        "/about",
        "/get-started",
        "/request-demo"
      ]
      urls = paths.map { |path| helpers.marketing_canonical_url(path) }
      xml = +%Q(<?xml version="1.0" encoding="UTF-8"?>\n)
      xml << %Q(<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n)
      urls.each { |loc| xml << %Q(  <url><loc>#{ERB::Util.html_escape(loc)}</loc></url>\n) }
      xml << "</urlset>\n"
      render plain: xml, content_type: "application/xml"
    end
  end
end
