class ReplacePasswordLoginWithEmailCodes < ActiveRecord::Migration[8.1]
  def change
    remove_column :users, :password_digest, :string
    add_column :users, :login_code_digest, :string
    add_column :users, :login_code_expires_at, :datetime
    change_column :users, :simplicate_organization_id, :string
  end
end
