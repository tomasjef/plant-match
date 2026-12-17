# Perenual's photo links are signed and stop working after 24 hours, so a plant
# keeps a lasting photo instead: its Perenual photo copied to Cloudinary, or,
# when that can't be done, iNaturalist's photo of the species.
class PlantPhoto
  LASTING_HOSTS = %w[res.cloudinary.com inaturalist-open-data.s3.amazonaws.com static.inaturalist.org].freeze
  MAX_WIDTH = 1200

  def self.lasting?(url)
    LASTING_HOSTS.include?(URI.parse(url.to_s).host)
  rescue URI::InvalidURIError
    false
  end

  # Cloudinary is set up by the CLOUDINARY_URL environment variable
  def self.cloudinary?
    Cloudinary.config.cloud_name.present? && Cloudinary.config.api_secret.present?
  end

  def initialize(plant, uploader: Cloudinary::Uploader, inaturalist: Inaturalist::Client.new,
                 cloudinary: self.class.cloudinary?)
    @plant = plant
    @cloudinary = cloudinary
    @uploader = uploader
    @inaturalist = inaturalist
  end

  # { url:, credit: } for a lasting photo, or nil
  def call(source_url)
    copy(source_url) || species_photo
  end

  private

  attr_reader :plant, :uploader, :inaturalist

  def copy(source_url)
    return if source_url.blank? || !@cloudinary

    upload = uploader.upload(source_url, public_id: "plant-match/#{key}", overwrite: true,
                                         transformation: { width: MAX_WIDTH, crop: "limit" }, timeout: 10)
    { url: upload["secure_url"], credit: nil }
  rescue StandardError => e
    Rails.logger.warn("Plant photo copy failed for #{plant.name}: #{e.class} - #{e.message}")
    nil
  end

  def species_photo
    inaturalist.species_photo(plant.scientific_name) || inaturalist.species_photo(plant.name)
  rescue StandardError => e
    Rails.logger.warn("iNaturalist photo lookup failed for #{plant.name}: #{e.class} - #{e.message}")
    nil
  end

  def key
    plant.perenual_id.present? ? "perenual-#{plant.perenual_id}" : plant.name.parameterize
  end
end
