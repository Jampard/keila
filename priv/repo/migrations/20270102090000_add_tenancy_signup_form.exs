defmodule Keila.Repo.Migrations.AddTenancySignupForm do
  use Ecto.Migration

  def change do
    alter table("tenancies") do
      add :signup_form_id, references("contacts_forms", on_delete: :nilify_all)
    end
  end
end
