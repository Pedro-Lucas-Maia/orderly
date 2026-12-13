package bti.pds.dinner.insights.domain;

import java.util.*;
import java.util.stream.Collectors;

public final class PurchaseSuggestionCalculator {
    private PurchaseSuggestionCalculator() {
    }

    public static List<PurchaseSuggestion> suggest(
            List<ProductDemand> demand,
            List<RecipeLine> recipes,
            List<StockItemSnapshot> items,
            int horizonDays
    ) {
        Map<Long, Double> rateByProduct = demand.stream()
                .collect(Collectors.toMap(ProductDemand::productId, ProductDemand::dailyDemandRate));

        Map<Long, Double> exactConsumption = new HashMap<>();
        Map<Long, List<Long>> affected = new HashMap<>();
        for (RecipeLine line : recipes) {
            double dailyRate = rateByProduct.getOrDefault(line.productId(), 0.0);
            double used = dailyRate * line.quantityPerUnit() * horizonDays;
            exactConsumption.merge(line.stockItemId(), used, Double::sum);
            affected.computeIfAbsent(line.stockItemId(), key -> new ArrayList<>()).add(line.productId());
        }

        List<PurchaseSuggestion> suggestions = new ArrayList<>();
        for (StockItemSnapshot item : items) {
            int predictedConsumption = (int) Math.ceil(exactConsumption.getOrDefault(item.id(), 0.0));
            int quantityToBuy = Math.max(0, predictedConsumption - item.currentQuantity());
            boolean belowMinimum = item.currentQuantity() <= item.minimumStock();
            suggestions.add(new PurchaseSuggestion(
                    item.id(),
                    item.name(),
                    item.unit(),
                    item.currentQuantity(),
                    item.minimumStock(),
                    predictedConsumption,
                    quantityToBuy,
                    belowMinimum,
                    List.copyOf(affected.getOrDefault(item.id(), List.of()))
            ));
        }

        suggestions.sort(Comparator
                .comparingInt(PurchaseSuggestion::quantityToBuy).reversed()
                .thenComparing(PurchaseSuggestion::belowMinimum, Comparator.reverseOrder()));
        return suggestions;
    }

    public record PurchaseSuggestion(
            Long stockItemId,
            String name,
            String unit,
            int currentQuantity,
            int minimumStock,
            int predictedConsumption,
            int quantityToBuy,
            boolean belowMinimum,
            List<Long> affectedProductIds
    ) {
    }
}
