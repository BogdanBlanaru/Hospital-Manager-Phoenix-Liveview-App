defmodule HospitalManagerWeb.Live.BackofficeLive.Index do
  use HospitalManagerWeb, :live_view
  use Gettext, backend: HospitalManagerWeb.Gettext

  alias HospitalManager.Backoffice
  alias HospitalManager.Utils.BreadcrumbHelper

  @impl true
  def mount(params, _session, socket) do
    socket =
      socket
      |> BreadcrumbHelper.assign_breadcrumbs(__MODULE__, :index, params)
      |> assign(page_title: gettext("Backoffice Portal"))
      |> assign(stats: Backoffice.get_dashboard_stats())
      |> assign(
        show_details: %{
          drugs: false,
          specialities: false,
          doctors: false,
          diagnoses: false,
          employed_doctors: false,
          inventory: false,
          patients: false,
          contract_types: false,
          laboratory_services: false,
          hospitalisations: false,
          suppliers: false,
          sequences: false,
          contracts: false,
          contract_laboratory_services: false
        }
      )

    {:ok, socket}
  end

  @impl true
  def handle_event("toggle_details", %{"for" => section}, socket) do
    section_atom = String.to_atom(section)

    new_state =
      Map.update(socket.assigns.show_details, section_atom, true, fn current_state ->
        !current_state
      end)

    {:noreply, assign(socket, :show_details, new_state)}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <div class="bg-gray-50 min-h-screen">
      <div class="container mx-auto px-4 sm:px-6 lg:px-8 py-12">
        <div class="text-center mb-16">
          <h1 class="text-4xl md:text-5xl font-extrabold text-gray-900 leading-tight">
            <span class="bg-clip-text text-transparent bg-gradient-to-r from-blue-500 to-indigo-600">
              {gettext("Backoffice Portal")}
            </span>
          </h1>
          <p class="mt-4 max-w-2xl mx-auto text-lg text-gray-500">
            {gettext("Welcome, Administrator. Manage your platform from this central hub.")}
          </p>
        </div>

        <div class="mb-12">
          <h2 class="text-2xl font-semibold text-gray-700 border-b-2 border-orange-200 pb-2 mb-8">
            {gettext("Patient Management")}
          </h2>
          <div class="space-y-6">
            <.stat_card
              link={~p"/backoffice/patients"}
              count={@stats.patient_count}
              title={gettext("Patients")}
              description={gettext("Manage patient records and demographics.")}
              icon="hero-users"
              color_classes="border-orange-500 bg-orange-100 text-orange-600"
              section_id="patients"
              show={@show_details[:patients]}
            >
              <:details>
                <h4 class="font-semibold text-gray-700 mb-3">{gettext("Breakdown by Gender")}</h4>
                <.bar_chart_row
                  label={gettext("Male")}
                  value={@stats.patient_details.by_gender["M"] || 0}
                  total={@stats.patient_count}
                  color_class="bg-sky-500"
                />
                <.bar_chart_row
                  label={gettext("Female")}
                  value={@stats.patient_details.by_gender["F"] || 0}
                  total={@stats.patient_count}
                  color_class="bg-pink-500"
                />
                <h4 class="font-semibold text-gray-700 mt-6 mb-3">
                  {gettext("Top 5 Insurance Houses")}
                </h4>
                <%= for {name, count} <- @stats.patient_details.by_insurance_house do %>
                  <.bar_chart_row
                    label={name}
                    value={count}
                    total={@stats.patient_count}
                    color_class="bg-orange-500"
                  />
                <% end %>
              </:details>
            </.stat_card>

            <.stat_card
              link={~p"/backoffice/departments"}
              count={@stats.department_count}
              title={gettext("Departments")}
              description={gettext("Manage hospital departments.")}
              icon="hero-building-library"
              color_classes="border-blue-500 bg-blue-100 text-blue-600"
              section_id="departments"
              show={@show_details[:departments]}
            >
              <:details>
                <p class="text-sm text-center text-gray-500 py-4">
                  {gettext("No detailed chart available for this section.")}
                </p>
              </:details>
            </.stat_card>
            <.stat_card
              link={~p"/backoffice/suppliers"}
              count={@stats.supplier_count}
              title={gettext("Suppliers")}
              description={gettext("Manage suppliers and their details.")}
              icon="hero-truck"
              color_classes="border-teal-500 bg-teal-100 text-teal-600"
              section_id="suppliers"
              show={@show_details[:suppliers]}
            >
              <:details>
                <h4 class="font-semibold text-gray-700 mb-3">{gettext("Recent Activity")}</h4>
                <div class="text-center border-b pb-4 mb-4">
                  <p class="text-2xl font-bold text-teal-600">
                    {@stats.supplier_details.recently_added_count}
                  </p>
                  <p class="text-xs font-medium text-gray-500 uppercase">
                    {gettext("Suppliers added in the last 30 days")}
                  </p>
                </div>
                <h4 class="font-semibold text-gray-700 mb-3">{gettext("Most Recently Added")}</h4>
                <ul class="space-y-1">
                  <%= for {name, tin} <- @stats.supplier_details.most_recent_list do %>
                    <li class="text-sm text-gray-600 truncate">
                      <span class="font-medium text-gray-800">{name}</span>
                      <span class="text-gray-500">({tin})</span>
                    </li>
                  <% end %>
                </ul>
              </:details>
            </.stat_card>
            <.stat_card
              link={~p"/backoffice/contracts"}
              count={@stats.contract_count}
              title={gettext("Contracts")}
              description={gettext("Manage supplier agreements and terms.")}
              icon="hero-document-duplicate-solid"
              color_classes="border-purple-500 bg-purple-100 text-purple-600"
              section_id="contracts"
              show={@show_details[:contracts]}
            >
              <:details>
                <div class="grid grid-cols-2 gap-4 text-center">
                  <div class="border-r border-gray-100">
                    <p class="text-2xl font-bold text-purple-600">
                      {@stats.contract_details.active_count}
                    </p>
                    <p class="text-xs font-medium text-gray-500 uppercase">
                      {gettext("Active")}
                    </p>
                  </div>
                  <div>
                    <p class="text-2xl font-bold text-red-600">
                      {@stats.contract_details.expiring_soon_count}
                    </p>
                    <p class="text-xs font-medium text-gray-500 uppercase">
                      {gettext("Expiring Soon")}
                    </p>
                  </div>
                </div>
                <h4 class="font-semibold text-gray-700 mt-6 mb-3 border-t pt-4">
                  {gettext("Most Recently Added Contracts")}
                </h4>
                <ul class="space-y-1">
                  <%= for {number, supplier_name} <- @stats.contract_details.most_recent_list do %>
                    <li class="text-sm text-gray-600 truncate">
                      <span class="font-medium text-gray-800">{number}</span>
                      <span class="text-gray-500">({supplier_name})</span>
                    </li>
                  <% end %>
                </ul>
              </:details>
            </.stat_card>

            <%!-- New Stat Card for Hospitalisations --%>
            <.stat_card
              link={~p"/backoffice/hospitalisations"}
              count={@stats.hospitalisation_count}
              title={gettext("Hospitalisations")}
              description={gettext("Overview and management of patient admissions.")}
              icon="hero-clipboard-document-list"
              color_classes="border-pink-500 bg-pink-100 text-pink-600"
              section_id="hospitalisations"
              show={@show_details[:hospitalisations]}
            >
              <:details>
                <h4 class="font-semibold text-gray-700 mb-3">{gettext("Active Hospitalisations")}</h4>
                <.bar_chart_row
                  label={gettext("Continuous Type")}
                  value={@stats.hospitalisation_details.continuous_count || 0}
                  total={@stats.hospitalisation_count}
                  color_class="bg-pink-500"
                />
                <h4 class="font-semibold text-gray-700 mt-6 mb-3">
                  {gettext("Recent Admissions")}
                </h4>
                <p class="text-sm text-gray-500">
                  {gettext("Details on recent admissions could be displayed here.")}
                </p>
              </:details>
            </.stat_card>
            <%!-- End New Stat Card --%>
          </div>
        </div>

        <div class="mb-12">
          <h2 class="text-2xl font-semibold text-gray-700 border-b-2 border-blue-200 pb-2 mb-8">
            {gettext("Nomenclatures")}
          </h2>
          <div class="space-y-6">
            <.stat_card
              link={~p"/backoffice/nomenclature/drugs"}
              count={@stats.drug_count}
              title={gettext("Drugs Nomenclature")}
              description={gettext("Manage the catalog of medical drugs.")}
              icon="hero-beaker"
              color_classes="border-blue-500 bg-blue-100 text-blue-600"
              section_id="drugs"
              show={@show_details[:drugs]}
            >
              <:details>
                <h4 class="font-semibold text-gray-700 mb-3">{gettext("Breakdown by Type")}</h4>
                <.bar_chart_row
                  label={gettext("Narcotic")}
                  value={@stats.drug_details.narcotic}
                  total={@stats.drug_count}
                  color_class="bg-red-500"
                />
                <.bar_chart_row
                  label={gettext("Special")}
                  value={@stats.drug_details.special}
                  total={@stats.drug_count}
                  color_class="bg-amber-500"
                />
                <.bar_chart_row
                  label={gettext("Brand")}
                  value={@stats.drug_details.brand}
                  total={@stats.drug_count}
                  color_class="bg-sky-500"
                />
                <.bar_chart_row
                  label={gettext("Fractional")}
                  value={@stats.drug_details.fractional}
                  total={@stats.drug_count}
                  color_class="bg-teal-500"
                />
              </:details>
            </.stat_card>
            <.stat_card
              link={~p"/backoffice/nomenclature/laboratory-services"}
              count={@stats.laboratory_service_count}
              title={gettext("Laboratory Services")}
              description={gettext("Manage laboratory tests and services.")}
              icon="hero-clipboard-document-check"
              color_classes="border-teal-500 bg-teal-100 text-teal-600"
              section_id="laboratory_services"
              show={@show_details[:laboratory_services]}
            >
              <:details>
                <h4 class="font-semibold text-gray-700 mb-3">
                  {gettext("Breakdown by Property")}
                </h4>
                <.bar_chart_row
                  label={gettext("High Level")}
                  value={@stats.laboratory_service_details.high_level}
                  total={@stats.laboratory_service_count}
                  color_class="bg-teal-500"
                />
                <.bar_chart_row
                  label={gettext("Rec. by PC")}
                  value={@stats.laboratory_service_details.rec_by_pc}
                  total={@stats.laboratory_service_count}
                  color_class="bg-sky-500"
                />
                <.bar_chart_row
                  label={gettext("Has Formula")}
                  value={@stats.laboratory_service_details.has_formula}
                  total={@stats.laboratory_service_count}
                  color_class="bg-indigo-500"
                />
                <.bar_chart_row
                  label={gettext("In Clinic")}
                  value={@stats.laboratory_service_details.in_clinic}
                  total={@stats.laboratory_service_count}
                  color_class="bg-rose-500"
                />
              </:details>
            </.stat_card>
            <.stat_card
              link={~p"/backoffice/contract-types"}
              count={@stats.contract_type_count}
              title={gettext("Contract Types")}
              description={gettext("Manage billing and payment agreements.")}
              icon="hero-document-text"
              color_classes="border-cyan-500 bg-cyan-100 text-cyan-600"
              section_id="contract_types"
              show={@show_details[:contract_types]}
            >
              <:details>
                <p class="text-sm text-center text-gray-500 py-4">
                  {gettext("No detailed chart available for this section.")}
                </p>
              </:details>
            </.stat_card>
            <.stat_card
              link={~p"/backoffice/contracts-lab-services"}
              count={@stats.contract_laboratory_service_count}
              title={gettext("Contract Service Pricing")}
              description={gettext("Manage prices for services on specific contracts.")}
              icon="hero-banknotes"
              color_classes="border-yellow-500 bg-yellow-100 text-yellow-600"
              section_id="contract_laboratory_services"
              show={@show_details[:contract_laboratory_services]}
            >
              <:details>
                <h4 class="font-semibold text-gray-700 mb-3">{gettext("Price Statistics")}</h4>
                <div class="grid grid-cols-3 gap-4 text-center">
                  <div>
                    <p class="text-xl font-bold text-green-600">
                      {Decimal.to_string(
                        @stats.contract_laboratory_service_details.min_price,
                        :normal
                      )}
                    </p>
                    <p class="text-xs font-medium text-gray-500 uppercase">{gettext("Min. Price")}</p>
                  </div>
                  <div class="border-x">
                    <p class="text-xl font-bold text-yellow-600">
                      {@stats.contract_laboratory_service_details.avg_price
                      |> Decimal.round(2)
                      |> Decimal.to_string()}
                    </p>
                    <p class="text-xs font-medium text-gray-500 uppercase">{gettext("Avg. Price")}</p>
                  </div>
                  <div>
                    <p class="text-xl font-bold text-red-600">
                      {Decimal.to_string(
                        @stats.contract_laboratory_service_details.max_price,
                        :normal
                      )}
                    </p>
                    <p class="text-xs font-medium text-gray-500 uppercase">{gettext("Max. Price")}</p>
                  </div>
                </div>
              </:details>
            </.stat_card>

            <.stat_card
              link={~p"/backoffice/nomenclature/specialities"}
              count={@stats.speciality_count}
              title={gettext("Specialities Nomenclature")}
              description={gettext("Administer medical specialities.")}
              icon="hero-academic-cap"
              color_classes="border-green-500 bg-green-100 text-green-600"
              section_id="specialities"
              show={@show_details[:specialities]}
            >
              <:details>
                <p class="text-sm text-center text-gray-500 py-4">
                  {gettext("No detailed chart available for this section.")}
                </p>
              </:details>
            </.stat_card>

            <.stat_card
              link={~p"/backoffice/nomenclature/doctors"}
              count={@stats.doctor_count}
              title={gettext("Doctors Nomenclature")}
              description={gettext("Manage the catalog of doctors.")}
              icon="hero-user-group"
              color_classes="border-indigo-500 bg-indigo-100 text-indigo-600"
              section_id="doctors"
              show={@show_details[:doctors]}
            >
              <:details>
                <p class="text-sm text-center text-gray-500 py-4">
                  {gettext("No detailed chart available for this section.")}
                </p>
              </:details>
            </.stat_card>

            <.stat_card
              link={~p"/backoffice/nomenclature/diagnoses"}
              count={@stats.diagnosis_count}
              title={gettext("Diagnoses Nomenclature")}
              description={gettext("Manage the catalog of medical diagnoses.")}
              icon="hero-clipboard-document-list"
              color_classes="border-rose-500 bg-rose-100 text-rose-600"
              section_id="diagnoses"
              show={@show_details[:diagnoses]}
            >
              <:details>
                <h4 class="font-semibold text-gray-700 mb-3">
                  {gettext("Breakdown by Entity Level")}
                </h4>
                <%= for {entity_level, count} <- @stats.diagnosis_details.by_entity_level do %>
                  <.bar_chart_row
                    label={gettext("Level %{level}", level: entity_level || gettext("Unknown"))}
                    value={count}
                    total={@stats.diagnosis_count}
                    color_class="bg-rose-500"
                  />
                <% end %>
              </:details>
            </.stat_card>
          </div>
        </div>

        <div class="mb-12">
          <h2 class="text-2xl font-semibold text-gray-700 border-b-2 border-emerald-200 pb-2 mb-8">
            {gettext("Employed Staff")}
          </h2>
          <div class="space-y-6">
            <.stat_card
              link={~p"/backoffice/doctors"}
              count={@stats.employed_doctor_count}
              title={gettext("Employed Doctors")}
              description={gettext("Manage hospital-employed doctors.")}
              icon="hero-user-circle"
              color_classes="border-emerald-500 bg-emerald-100 text-emerald-600"
              section_id="employed_doctors"
              show={@show_details[:employed_doctors]}
            >
              <:details>
                <h4 class="font-semibold text-gray-700 mb-3">{gettext("Breakdown by Speciality")}</h4>
                <%= for {speciality, count} <- @stats.employed_doctor_details.by_speciality do %>
                  <.bar_chart_row
                    label={speciality}
                    value={count}
                    total={@stats.employed_doctor_count}
                    color_class="bg-emerald-500"
                  />
                <% end %>
              </:details>
            </.stat_card>
          </div>
        </div>

        <div>
          <h2 class="text-2xl font-semibold text-gray-700 border-b-2 border-purple-200 pb-2 mb-8">
            {gettext("Inventories")}
          </h2>
          <div class="space-y-6">
            <.stat_card
              link={~p"/backoffice/pharmacy/inventory"}
              count={@stats.inventory_item_count}
              title={gettext("Pharmacy Inventory")}
              description={gettext("Oversee the pharmacy stock levels.")}
              icon="hero-archive-box"
              color_classes="border-purple-500 bg-purple-100 text-purple-600"
              section_id="inventory"
              show={@show_details[:inventory]}
            >
              <:details>
                <h4 class="font-semibold text-gray-700 mb-3">{gettext("Breakdown by Store")}</h4>
                <%= for {store, count} <- @stats.inventory_details.by_store do %>
                  <.bar_chart_row
                    label={store}
                    value={count}
                    total={@stats.inventory_item_count}
                    color_class="bg-purple-500"
                  />
                <% end %>

                <div class="mt-4 pt-4 border-t border-gray-100 text-center">
                  <p class="text-2xl font-bold text-red-600">
                    {@stats.inventory_details.expiring_soon_count}
                  </p>
                  <p class="text-xs font-medium text-gray-500 uppercase">
                    {gettext("Items expiring in next 30 days")}
                  </p>
                </div>
              </:details>
            </.stat_card>
          </div>
        </div>

        <div class="mt-16">
          <h2 class="text-2xl font-semibold text-gray-700 border-b-2 border-orange-200 pb-2 mb-8">
            {gettext("System Administration")}
          </h2>
          <div class="space-y-6">
            <.stat_card
              link={~p"/backoffice/admin/sequences"}
              count={@stats.sequence_count}
              title={gettext("Document Sequences")}
              description={gettext("Configure automatic number generation for documents.")}
              icon="hero-hashtag"
              color_classes="border-orange-500 bg-orange-100 text-orange-600"
              section_id="sequences"
              show={@show_details[:sequences]}
            >
              <:details>
                <h4 class="font-semibold text-gray-700 mb-3">
                  {gettext("Breakdown by Document Type")}
                </h4>
                <%= for {doc_type, count} <- @stats.sequence_details.by_doc_type do %>
                  <.bar_chart_row
                    label={doc_type}
                    value={count}
                    total={@stats.sequence_count}
                    color_class="bg-orange-500"
                  />
                <% end %>

                <div class="mt-4 pt-4 border-t border-gray-100 text-center">
                  <p class="text-2xl font-bold text-green-600">
                    {@stats.sequence_details.active_sequences}
                  </p>
                  <p class="text-xs font-medium text-gray-500 uppercase">
                    {gettext("Active sequences (in use)")}
                  </p>
                </div>
              </:details>
            </.stat_card>
          </div>
        </div>
      </div>
    </div>
    """
  end

  # Reusable Stat Card Component with Dropdown
  attr :link, :any, required: true
  attr :count, :integer, required: true
  attr :title, :string, required: true
  attr :description, :string, required: true
  attr :icon, :string, required: true
  attr :color_classes, :string, required: true
  attr :section_id, :string, required: true
  attr :show, :boolean, required: true
  slot :details, required: true

  defp stat_card(assigns) do
    [border_class, bg_class, text_class] = String.split(assigns.color_classes)

    assigns =
      assigns
      |> assign(:border_class, border_class)
      |> assign(:bg_class, bg_class)
      |> assign(:text_class, text_class)

    ~H"""
    <div class={"p-6 bg-white rounded-xl shadow-md transition-all duration-300 hover:shadow-xl border-l-4 #{@border_class}"}>
      <div class="flex justify-between items-start gap-4">
        <div class="flex-1">
          <.link patch={@link} class="group">
            <div class="flex items-center space-x-4">
              <div class={"p-3 rounded-full #{@bg_class}"}>
                <.icon name={@icon} class={"h-6 w-6 #{@text_class}"} />
              </div>
              <h3 class="text-lg font-bold text-gray-800 group-hover:text-blue-600">{@title}</h3>
            </div>
            <p class="mt-2 text-sm text-gray-600 ml-16">{@description}</p>
          </.link>
        </div>

        <div class="flex items-center space-x-4">
          <div class="text-right flex-shrink-0">
            <p class="text-5xl font-bold text-gray-800">{@count}</p>
            <p class="text-xs font-medium text-gray-400 uppercase tracking-wider">
              {gettext("Entries")}
            </p>
          </div>
          <button
            phx-click="toggle_details"
            phx-value-for={@section_id}
            aria-label={gettext("Toggle details")}
            class="p-2 rounded-full hover:bg-gray-100 text-gray-500"
          >
            <.icon
              name={if @show, do: "hero-chevron-up-solid", else: "hero-chevron-down-solid"}
              class="h-6 w-6"
            />
          </button>
        </div>
      </div>

      <%= if @show do %>
        <div class="mt-4 pt-4 border-t border-gray-200 animate-fade-in-down">
          {render_slot(@details)}
        </div>
      <% end %>
    </div>
    """
  end

  # Reusable Bar Chart Row Component
  attr :label, :string, required: true
  attr :value, :integer, required: true
  attr :total, :integer, required: true
  attr :color_class, :string, required: true

  defp bar_chart_row(assigns) do
    percentage =
      if assigns.total > 0, do: round(assigns.value / assigns.total * 100), else: 0

    assigns = assign(assigns, :percentage, percentage)

    ~H"""
    <div
      class="flex items-center space-x-4 text-sm mb-2 group"
      title={"#{gettext("Total")}: #{@value}"}
    >
      <div class="w-1/4 text-gray-600 truncate">{@label}</div>
      <div class="w-3/4 flex items-center space-x-2">
        <div class="flex-grow bg-gray-200 rounded-full h-5 relative">
          <div
            class={"#{@color_class} h-5 rounded-full text-white text-xs flex items-center justify-center font-bold transition-all duration-500"}
            style={"width: #{@percentage}%"}
          >
            <%= if @percentage > 0 do %>
              {@percentage}%
            <% end %>
          </div>
        </div>
        <div class="w-16 text-right font-semibold text-gray-800">{@value}</div>
      </div>
    </div>
    """
  end
end
