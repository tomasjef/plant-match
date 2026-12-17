require "test_helper"

class PlantPhotoTest < ActiveSupport::TestCase
  test "copies the Perenual photo to Cloudinary" do
    uploader = FakeUploader.new
    photo = PlantPhoto.new(plant, uploader: uploader, inaturalist: FakeInaturalist.new, cloudinary: true)
                      .call("https://perenual.example/photo.jpg?X-Amz-Expires=86400")

    assert_equal "https://res.cloudinary.com/demo/image/upload/plant-match/perenual-12345.jpg", photo[:url]
    assert_nil photo[:credit]
    assert_equal "plant-match/perenual-12345", uploader.options[:public_id]
  end

  test "falls back to iNaturalist when the copy fails" do
    inaturalist = FakeInaturalist.new
    photo = PlantPhoto.new(plant, uploader: FakeUploader.new(fail: true), inaturalist: inaturalist, cloudinary: true)
                      .call("https://perenual.example/expired.jpg")

    assert_equal "https://inaturalist-open-data.s3.amazonaws.com/photos/1/large.jpg", photo[:url]
    assert_equal "(c) someone, some rights reserved (CC BY)", photo[:credit]
    assert_equal ["Maranta leuconeura"], inaturalist.names
  end

  test "uses iNaturalist when Cloudinary isn't set up" do
    uploader = FakeUploader.new
    photo = PlantPhoto.new(plant, uploader: uploader, inaturalist: FakeInaturalist.new, cloudinary: false)
                      .call("https://perenual.example/photo.jpg")

    assert_nil uploader.options
    assert photo[:url].start_with?("https://inaturalist-open-data")
  end

  test "knows which photo links last" do
    assert PlantPhoto.lasting?("https://res.cloudinary.com/demo/image/upload/monstera.jpg")
    assert PlantPhoto.lasting?("https://inaturalist-open-data.s3.amazonaws.com/photos/1/large.jpg")
    assert_not PlantPhoto.lasting?("https://s3.us-central-1.wasabisys.com/perenual/species_image/1.jpg?X-Amz-Expires=86400")
    assert_not PlantPhoto.lasting?(nil)
  end

  private

  def plant
    Plant.new(perenual_id: 12_345, name: "Prayer Plant", scientific_name: "Maranta leuconeura")
  end

  class FakeUploader
    attr_reader :options

    def initialize(fail: false)
      @fail = fail
    end

    def upload(_source, options)
      @options = options
      raise "Resource not found" if @fail

      { "secure_url" => "https://res.cloudinary.com/demo/image/upload/#{options[:public_id]}.jpg" }
    end
  end

  class FakeInaturalist
    attr_reader :names

    def initialize
      @names = []
    end

    def species_photo(name)
      @names << name
      { url: "https://inaturalist-open-data.s3.amazonaws.com/photos/1/large.jpg", credit: "(c) someone, some rights reserved (CC BY)" }
    end
  end
end
