defmodule SwarmAI.Job do
  use Ecto.Schema
  import Ecto.Changeset

  schema "jobs" do
    field :playbook_path, :string
    field :engine, :string
    field :state, :string, default: "pending"
    field :ctx, :map, default: %{}
    has_many :steps, SwarmAI.JobStep
    timestamps()
  end

  def changeset(job, attrs) do
    job
    |> cast(attrs, [:playbook_path, :engine, :state, :ctx])
    |> validate_required([:playbook_path, :engine, :state])
  end
end


