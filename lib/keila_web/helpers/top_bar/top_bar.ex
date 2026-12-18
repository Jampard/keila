defmodule KeilaWeb.TopBar do
  @moduledoc """
  A bar the operator renders above the menu (endo's merchant bar), read once from the file
  `KEILA_TOP_BAR_PATH` names. Its CSS hides the elements marked `data-endo-brand`.
  """

  @spec html() :: String.t()
  def html do
    :keila
    |> Application.get_env(__MODULE__, [])
    |> Keyword.get(:html, "")
  end

  @spec present?() :: boolean()
  def present?, do: html() != ""
end
