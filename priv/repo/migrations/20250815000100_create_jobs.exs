defmodule SwarmAI.Repo.Migrations.CreateJobs do
  use Ecto.Migration

  def change do
    create table(:jobs, primary_key: true) do
      add :playbook_path, :string, null: false
      add :engine, :string, null: false
      add :state, :string, null: false, default: "pending"
      add :ctx, :map, null: false, default: %{}
      timestamps()
    end

    create table(:job_steps, primary_key: true) do
      add :job_id, references(:jobs, on_delete: :delete_all), null: false
      add :step_id, :string, null: false
      add :role, :string, null: false
      add :deps, {:array, :string}, null: false, default: []
      add :params, :map, null: false, default: %{}
      add :state, :string, null: false, default: "pending" # pending|running|success|error|skipped
      add :result, :map
      add :error, :string
      timestamps()
    end

    create index(:job_steps, [:job_id])
    create unique_index(:job_steps, [:job_id, :step_id])
  end
end


