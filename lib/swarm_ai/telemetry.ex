defmodule SwarmAI.Telemetry do
  @moduledoc false
  import Telemetry.Metrics

  def metrics do
    [
      summary("oban.job.stop.duration", unit: {:native, :millisecond}),
      summary("phoenix.endpoint.stop.duration", unit: {:native, :millisecond})
    ]
  end
end


