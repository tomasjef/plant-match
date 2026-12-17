namespace :plants do
  desc "Give plants still on Perenual's day-long photo links a lasting photo"
  task photos: :environment do
    puts "Cloudinary isn't set up (CLOUDINARY_URL): iNaturalist photos only" unless PlantPhoto.cloudinary?

    Plant.find_each do |plant|
      next if PlantPhoto.lasting?(plant.image_url)

      photo = PlantPhoto.new(plant).call(plant.api_image_url.presence || plant.image_url)
      unless photo
        puts "No photo found: #{plant.name}"
        next
      end

      plant.api_data["photo_credit"] = photo[:credit]
      plant.update!(image_url: photo[:url], api_image_url: nil)
      puts "#{plant.name}: #{photo[:credit] ? 'iNaturalist' : 'Cloudinary'}"
    end
  end
end
