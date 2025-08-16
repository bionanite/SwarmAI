defmodule SwarmAI.Repo.Migrations.CreateCoreSchema do
  use Ecto.Migration

  def change do
    create table(:tenants) do
      add :name, :string, null: false
      add :plan, :string, null: false, default: "free"
      timestamps()
    end

    create table(:users) do
      add :email, :string, null: false
      add :hashed_password, :string
      add :tenant_id, references(:tenants, on_delete: :delete_all), null: false
      timestamps()
    end
    create index(:users, [:tenant_id])
    create unique_index(:users, [:email])

    create table(:playbook_runs) do
      add :status, :string, null: false, default: "pending"
      add :prompt_text, :text
      add :final_result, :map
      add :user_id, references(:users, on_delete: :nilify_all)
      add :tenant_id, references(:tenants, on_delete: :delete_all), null: false
      timestamps()
    end
    create index(:playbook_runs, [:tenant_id])

    create table(:artifacts) do
      add :name, :string, null: false
      add :storage_path, :string, null: false
      add :content_type, :string
      add :byte_size, :integer
      add :playbook_run_id, references(:playbook_runs, on_delete: :delete_all), null: false
      add :tenant_id, references(:tenants, on_delete: :delete_all), null: false
      timestamps()
    end
    create index(:artifacts, [:tenant_id])
    create index(:artifacts, [:playbook_run_id])
  end
end


