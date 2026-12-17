require "net/http"
require "json"

module Inaturalist
  # iNaturalist's taxon photos: free, no key, and the links don't expire
  class Client
    BASE_URL = "https://api.inaturalist.org/v1"
    TIMEOUT_SECONDS = 5

    # The default photo of the taxon with this scientific or common name, as
    # { url:, credit: }, or nil. Photos without a Creative Commons licence are
    # skipped.
    def species_photo(name)
      query = taxon_name(name)
      return if query.blank?

      taxon = exact_match(get("/taxa", q: query, is_active: true, per_page: 10), query)
      photo = taxon&.dig("default_photo")
      return if photo.blank? || photo["license_code"].blank?

      { url: photo["medium_url"].to_s.sub("/medium.", "/large."), credit: photo["attribution"] }
    end

    private

    # Searches rank broader groups first ("Begonia" → the order Cucurbitales),
    # so only a taxon whose own or common name is the query will do
    def exact_match(response, query)
      Array(response["results"]).find do |taxon|
        [taxon["name"], taxon["preferred_common_name"], taxon["matched_term"]].any? { |name| name.to_s.casecmp?(query) }
      end
    end

    # iNaturalist lists species, not cultivars: "Chlorophytum comosum 'Vittatum'"
    # → "Chlorophytum comosum", "Spathiphyllum (group)" → "Spathiphyllum"
    def taxon_name(name)
      name.to_s.gsub(/'[^']*'|\([^)]*\)/, " ").squish
    end

    def get(path, params = {})
      uri = URI("#{BASE_URL}#{path}")
      uri.query = URI.encode_www_form(params)

      response = Net::HTTP.start(uri.hostname, uri.port, use_ssl: true,
                                                         open_timeout: TIMEOUT_SECONDS,
                                                         read_timeout: TIMEOUT_SECONDS) do |http|
        http.get(uri)
      end

      raise "iNaturalist error: #{response.code}" unless response.is_a?(Net::HTTPSuccess)

      JSON.parse(response.body)
    end
  end
end
