defmodule Chargebeex.ClientAvailabilityTest do
  use ExUnit.Case, async: true

  alias Chargebeex.Client

  test "the Hackney client is selected when hackney is available" do
    assert Client.ensure_available!(Client.Hackney, :hackney) == Client.Hackney
  end

  test "selecting the Hackney client without hackney names the dependency to add" do
    assert_raise ArgumentError, ~r/Add \{:hackney, "~> 4\.0"\}/, fn ->
      Client.ensure_available!(Client.Hackney, :module_that_does_not_exist)
    end
  end

  test "other clients are returned without any availability check" do
    assert Client.ensure_available!(Client.Req, :module_that_does_not_exist) == Client.Req
  end
end
