require "io/console"

namespace :admin do
  desc "Создать первого администратора EventSpace"
  task create: :environment do
    role = Role.find_by!(code: "admin")
    abort "Администратор уже существует." if role.users.exists?

    console = IO.console
    abort "Откройте интерактивный терминал, чтобы ввести пароль." unless console

    print "Имя: "
    name = console.gets&.strip
    print "Электронная почта: "
    email = console.gets&.strip
    password = console.getpass("Пароль: ")
    confirmation = console.getpass("Повторите пароль: ")

    role.with_lock do
      abort "Администратор уже существует." if role.users.exists?

      admin = role.users.new(name: name, email: email, password: password, password_confirmation: confirmation)
      abort admin.errors.map(&:message).join("\n") unless admin.save
    end
    puts "Администратор создан."
  end
end
