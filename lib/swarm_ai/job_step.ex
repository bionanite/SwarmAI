defmodule SwarmAI.JobStep do
  use Ecto.Schema
  import Ecto.Changeset

  schema "job_steps" do
    belongs_to :job, SwarmAI.Job
    field :step_id, :string
    field :role, :string
    field :deps, {:array, :string}, default: []
    field :params, :map, default: %{}
    field :state, :string, default: "pending"
    field :result, :map
    field :error, :string
    timestamps()
  end

  def changeset(step, attrs) do
    step
    |> cast(attrs, [:job_id, :step_id, :role, :deps, :params, :state, :result, :error])
    |> validate_required([:job_id, :step_id, :role, :deps, :params, :state])
  end
end


