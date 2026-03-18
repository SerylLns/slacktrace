User.find_or_create_by!(email: "admin@slacktrace.local") do |u|
  u.name = "Admin"
  u.password = "password"
  u.password_confirmation = "password"
  u.role = :admin
end

puts "Seed admin créé : admin@slacktrace.local / password"
