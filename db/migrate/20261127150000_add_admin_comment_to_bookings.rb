class AddAdminCommentToBookings < ActiveRecord::Migration[8.1]
  def change
    add_column :bookings, :admin_comment, :text
  end
end
