defmodule SwarmAI.Genes.Core.FinancialCalculator do
  @moduledoc """
  Atomic Financial Calculation Gene for universal monetary computations across all industries.
  Handles taxes, discounts, totals, payments, interest, and currency operations.
  
  This is a pure calculation engine - no business logic, storage, or workflow.
  Used by billing agents, pricing agents, and financial processing agents across industries.
  
  ## Version History
  - v3.0.0: UGDI compliance, multi-currency support, industry-agnostic calculations
  
  ## Features
  - Line item calculations (quantity × price with modifiers)
  - Tax calculations (single, multiple, compound tax rates)
  - Discount processing (percentage, fixed amount, tiered discounts)
  - Payment processing calculations (splits, partial payments)
  - Interest and financing calculations
  - Multi-currency conversion and calculations
  - Rounding and precision handling
  - Calculation audit trails
  
  ## Example Usage
  
      # Calculate order total with tax and discount
      iex> SwarmAI.Genes.Core.FinancialCalculator.calculate_total(%{
      ...>   line_items: [
      ...>     %{quantity: 2, unit_price: 50.00, description: "Product A"},
      ...>     %{quantity: 1, unit_price: 25.00, description: "Product B"}
      ...>   ],
      ...>   tax_rates: [%{rate: 0.08, name: "Sales Tax"}],
      ...>   discounts: [%{type: "percentage", value: 0.10, description: "10% Off"}],
      ...>   ctx: %{}
      ...> })
      {:ok, %{
      ...>   subtotal: 125.00,
      ...>   discount_amount: 12.50,
      ...>   taxable_amount: 112.50,
      ...>   tax_amount: 9.00,
      ...>   total_amount: 121.50,
      ...>   calculation_breakdown: [...],
      ...>   ctx: %{}
      ...> }}
      
      # Calculate payment split
      iex> SwarmAI.Genes.Core.FinancialCalculator.split_payment(%{
      ...>   total_amount: 500.00,
      ...>   payment_methods: [
      ...>     %{type: "card", amount: 300.00},
      ...>     %{type: "cash", amount: 200.00}
      ...>   ],
      ...>   ctx: %{}
      ...> })
      {:ok, %{
      ...>   payment_valid: true,
      ...>   remaining_balance: 0.00,
      ...>   payment_breakdown: [...],
      ...>   ctx: %{}
      ...> }}
  """
  
  use SwarmAI.GeneInterface
  
  @impl true
  def spec do
    %{
      id: "core/financial_calculator@3.0.0",
      version: "3.0.0",
      name: "Financial Calculator",
      description: "Atomic financial calculations for universal monetary operations",
      inputs: [
        :operation,        # calculate_total, split_payment, calculate_tax, etc.
        :line_items,      # Array of items with quantity, price, modifiers
        :tax_rates,       # Array of tax configurations
        :discounts,       # Array of discount configurations  
        :payment_data,    # Payment information for processing
        :currency_config, # Currency and precision settings
        :rounding_rules,  # How to handle rounding
        :ctx             # Execution context
      ],
      outputs: [
        :subtotal,           # Pre-tax, pre-discount amount
        :discount_amount,    # Total discount applied
        :taxable_amount,     # Amount subject to tax
        :tax_amount,         # Total tax calculated
        :total_amount,       # Final amount due
        :calculation_breakdown, # Step-by-step calculation details
        :currency_info,      # Currency metadata
        :rounding_applied,   # Rounding adjustments made
        :ctx                # Updated context
      ],
      calculation_types: [
        :line_item_total,    # Basic quantity × price calculations
        :tax_calculation,    # Single and compound tax calculations
        :discount_application, # Various discount types and combinations
        :payment_split,      # Payment method allocations
        :interest_calculation, # Interest and financing calculations
        :currency_conversion, # Multi-currency calculations
        :precision_rounding  # Proper monetary rounding
      ]
    }
  end
  
  @impl true
  def process(%{operation: operation, ctx: ctx} = params) when is_map(params) and is_map(ctx) do
    case UGDIValidator.validate_input(params, spec()) do
      {:ok, validated_params} ->
        execute_calculation(operation, validated_params)
      {:error, errors} ->
        {:error, %{errors: errors, ctx: ctx}}
    end
  end
  
  # Main calculation operations
  
  defp execute_calculation("calculate_total", %{line_items: line_items, ctx: ctx} = params) do
    try do
      # Step 1: Calculate subtotal from line items
      subtotal_result = calculate_line_items_total(line_items)
      
      # Step 2: Apply discounts
      discount_result = apply_discounts(subtotal_result.total, Map.get(params, :discounts, []))
      
      # Step 3: Calculate taxes on discounted amount
      tax_result = calculate_taxes(discount_result.final_amount, Map.get(params, :tax_rates, []))
      
      # Step 4: Calculate final total
      final_total = discount_result.final_amount + tax_result.total_tax
      
      # Step 5: Apply rounding rules
      rounding_config = Map.get(params, :rounding_rules, %{method: "round_to_cent"})
      rounded_total = apply_rounding(final_total, rounding_config)
      
      # Build comprehensive breakdown
      calculation_breakdown = build_calculation_breakdown(
        subtotal_result, discount_result, tax_result, rounded_total
      )
      
      {:ok, %{
        subtotal: subtotal_result.total,
        discount_amount: discount_result.discount_amount,
        taxable_amount: discount_result.final_amount,
        tax_amount: tax_result.total_tax,
        total_amount: rounded_total.final_amount,
        calculation_breakdown: calculation_breakdown,
        line_item_count: length(line_items),
        currency_info: extract_currency_info(params),
        rounding_applied: rounded_total.rounding_adjustment,
        ctx: ctx
      }}
      
    rescue
      error ->
        {:error, %{
          error: "Calculation failed",
          details: Exception.message(error),
          operation: "calculate_total",
          ctx: ctx
        }}
    end
  end
  
  defp execute_calculation("split_payment", %{total_amount: total_amount, payment_methods: payment_methods, ctx: ctx}) do
    try do
      # Calculate payment allocation
      payment_total = Enum.reduce(payment_methods, 0.0, fn method, acc ->
        acc + Map.get(method, :amount, 0.0)
      end)
      
      # Validate payment amounts
      remaining_balance = total_amount - payment_total
      payment_valid = abs(remaining_balance) < 0.01  # Allow for rounding differences
      
      # Build payment breakdown
      payment_breakdown = Enum.map(payment_methods, fn method ->
        percentage = if total_amount > 0, do: method.amount / total_amount * 100, else: 0
        
        %{
          type: method.type,
          amount: method.amount,
          percentage: Float.round(percentage, 2),
          valid: method.amount >= 0
        }
      end)
      
      {:ok, %{
        total_expected: total_amount,
        total_provided: payment_total,
        remaining_balance: Float.round(remaining_balance, 2),
        payment_valid: payment_valid,
        payment_breakdown: payment_breakdown,
        payment_count: length(payment_methods),
        ctx: ctx
      }}
      
    rescue
      error ->
        {:error, %{
          error: "Payment split calculation failed", 
          details: Exception.message(error),
          ctx: ctx
        }}
    end
  end
  
  defp execute_calculation("calculate_tax", %{amount: amount, tax_rates: tax_rates, ctx: ctx}) do
    try do
      tax_result = calculate_taxes(amount, tax_rates)
      
      {:ok, %{
        taxable_amount: amount,
        tax_breakdown: tax_result.tax_breakdown,
        total_tax: tax_result.total_tax,
        amount_with_tax: amount + tax_result.total_tax,
        effective_tax_rate: if(amount > 0, do: tax_result.total_tax / amount, else: 0),
        ctx: ctx
      }}
      
    rescue
      error ->
        {:error, %{error: "Tax calculation failed", details: Exception.message(error), ctx: ctx}}
    end
  end
  
  defp execute_calculation("apply_discount", %{amount: amount, discounts: discounts, ctx: ctx}) do
    try do
      discount_result = apply_discounts(amount, discounts)
      
      {:ok, %{
        original_amount: amount,
        discount_breakdown: discount_result.discount_breakdown,
        total_discount: discount_result.discount_amount,
        final_amount: discount_result.final_amount,
        discount_percentage: if(amount > 0, do: discount_result.discount_amount / amount * 100, else: 0),
        ctx: ctx
      }}
      
    rescue
      error ->
        {:error, %{error: "Discount calculation failed", details: Exception.message(error), ctx: ctx}}
    end
  end
  
  defp execute_calculation("calculate_interest", %{principal: principal, rate: annual_rate, period_months: months, ctx: ctx}) do
    try do
      # Simple interest calculation
      monthly_rate = annual_rate / 12
      simple_interest = principal * annual_rate * (months / 12)
      
      # Compound interest calculation  
      compound_interest = principal * :math.pow(1 + monthly_rate, months) - principal
      
      # Monthly payment calculation (if loan)
      monthly_payment = if monthly_rate > 0 do
        principal * (monthly_rate * :math.pow(1 + monthly_rate, months)) / 
        (:math.pow(1 + monthly_rate, months) - 1)
      else
        principal / months
      end
      
      {:ok, %{
        principal: principal,
        annual_rate: annual_rate,
        period_months: months,
        simple_interest: Float.round(simple_interest, 2),
        compound_interest: Float.round(compound_interest, 2),
        monthly_payment: Float.round(monthly_payment, 2),
        total_with_interest: Float.round(principal + compound_interest, 2),
        ctx: ctx
      }}
      
    rescue
      error ->
        {:error, %{error: "Interest calculation failed", details: Exception.message(error), ctx: ctx}}
    end
  end
  
  defp execute_calculation("convert_currency", %{amount: amount, from_currency: from, to_currency: to, exchange_rate: rate, ctx: ctx}) do
    try do
      converted_amount = amount * rate
      
      {:ok, %{
        original_amount: amount,
        original_currency: from,
        converted_amount: Float.round(converted_amount, 2),
        target_currency: to,
        exchange_rate: rate,
        conversion_timestamp: DateTime.utc_now(),
        ctx: ctx
      }}
      
    rescue
      error ->
        {:error, %{error: "Currency conversion failed", details: Exception.message(error), ctx: ctx}}
    end
  end
  
  defp execute_calculation(operation, %{ctx: ctx}) do
    {:error, %{error: "Unknown calculation operation", operation: operation, ctx: ctx}}
  end
  
  # Helper calculation functions
  
  defp calculate_line_items_total(line_items) do
    line_item_results = Enum.map(line_items, fn item ->
      quantity = Map.get(item, :quantity, 1)
      unit_price = Map.get(item, :unit_price, 0.0)
      line_total = quantity * unit_price
      
      %{
        description: Map.get(item, :description, "Item"),
        quantity: quantity,
        unit_price: unit_price,
        line_total: line_total,
        modifiers: Map.get(item, :modifiers, [])
      }
    end)
    
    total = Enum.reduce(line_item_results, 0.0, fn item, acc ->
      acc + item.line_total
    end)
    
    %{
      total: total,
      line_items: line_item_results,
      item_count: length(line_items)
    }
  end
  
  defp apply_discounts(amount, discounts) do
    discount_results = Enum.map(discounts, fn discount ->
      discount_amount = case discount.type do
        "percentage" ->
          amount * Map.get(discount, :value, 0.0)
        "fixed" ->
          Map.get(discount, :value, 0.0)
        "tiered" ->
          calculate_tiered_discount(amount, Map.get(discount, :tiers, []))
        _ ->
          0.0
      end
      
      %{
        type: discount.type,
        description: Map.get(discount, :description, "Discount"),
        discount_amount: discount_amount,
        original_value: Map.get(discount, :value, 0.0)
      }
    end)
    
    total_discount = Enum.reduce(discount_results, 0.0, fn discount, acc ->
      acc + discount.discount_amount
    end)
    
    # Ensure discount doesn't exceed original amount
    capped_discount = min(total_discount, amount)
    
    %{
      discount_amount: capped_discount,
      final_amount: amount - capped_discount,
      discount_breakdown: discount_results,
      discount_capped: capped_discount < total_discount
    }
  end
  
  defp calculate_taxes(amount, tax_rates) do
    tax_results = Enum.map(tax_rates, fn tax_rate ->
      rate = Map.get(tax_rate, :rate, 0.0)
      tax_amount = amount * rate
      
      %{
        name: Map.get(tax_rate, :name, "Tax"),
        rate: rate,
        rate_percentage: rate * 100,
        taxable_amount: amount,
        tax_amount: tax_amount
      }
    end)
    
    total_tax = Enum.reduce(tax_results, 0.0, fn tax, acc ->
      acc + tax.tax_amount
    end)
    
    %{
      total_tax: total_tax,
      tax_breakdown: tax_results,
      effective_rate: if(amount > 0, do: total_tax / amount, else: 0)
    }
  end
  
  defp calculate_tiered_discount(amount, tiers) do
    # Find applicable tier based on amount
    applicable_tier = Enum.find(tiers, fn tier ->
      min_amount = Map.get(tier, :min_amount, 0)
      max_amount = Map.get(tier, :max_amount, :infinity)
      
      amount >= min_amount and (max_amount == :infinity or amount <= max_amount)
    end)
    
    case applicable_tier do
      nil -> 0.0
      tier -> 
        case tier.discount_type do
          "percentage" -> amount * Map.get(tier, :discount_value, 0.0)
          "fixed" -> Map.get(tier, :discount_value, 0.0)
          _ -> 0.0
        end
    end
  end
  
  defp apply_rounding(amount, rounding_config) do
    method = Map.get(rounding_config, :method, "round_to_cent")
    
    rounded_amount = case method do
      "round_to_cent" ->
        Float.round(amount, 2)
      "round_up" ->
        Float.ceil(amount, 2)
      "round_down" ->
        Float.floor(amount, 2)
      "round_to_nearest_nickel" ->
        Float.round(amount * 20) / 20
      "round_to_nearest_dollar" ->
        Float.round(amount)
      _ ->
        Float.round(amount, 2)
    end
    
    rounding_adjustment = rounded_amount - amount
    
    %{
      original_amount: amount,
      final_amount: rounded_amount,
      rounding_adjustment: rounding_adjustment,
      rounding_method: method
    }
  end
  
  defp build_calculation_breakdown(subtotal_result, discount_result, tax_result, rounded_total) do
    %{
      steps: [
        %{
          step: 1,
          description: "Calculate line items subtotal",
          amount: subtotal_result.total,
          details: "#{subtotal_result.item_count} items"
        },
        %{
          step: 2, 
          description: "Apply discounts",
          amount: -discount_result.discount_amount,
          details: "#{length(discount_result.discount_breakdown)} discounts applied"
        },
        %{
          step: 3,
          description: "Calculate taxes",
          amount: tax_result.total_tax,
          details: "#{length(tax_result.tax_breakdown)} tax rates applied"
        },
        %{
          step: 4,
          description: "Apply rounding",
          amount: rounded_total.rounding_adjustment,
          details: "Rounding method: #{rounded_total.rounding_method}"
        }
      ],
      summary: %{
        subtotal: subtotal_result.total,
        total_discounts: discount_result.discount_amount,
        total_taxes: tax_result.total_tax,
        rounding_adjustment: rounded_total.rounding_adjustment,
        final_total: rounded_total.final_amount
      }
    }
  end
  
  defp extract_currency_info(params) do
    currency_config = Map.get(params, :currency_config, %{})
    
    %{
      currency_code: Map.get(currency_config, :currency_code, "USD"),
      decimal_places: Map.get(currency_config, :decimal_places, 2),
      currency_symbol: Map.get(currency_config, :currency_symbol, "$"),
      thousands_separator: Map.get(currency_config, :thousands_separator, ","),
      decimal_separator: Map.get(currency_config, :decimal_separator, ".")
    }
  end
end