package bti.pds.dinner.insights.domain;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import java.time.LocalDate;
import java.time.temporal.ChronoUnit;
import java.util.Comparator;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.function.Function;
import java.util.stream.Collectors;

@Component
public class PcBuilderBundleActionStrategy implements CriticalLotActionStrategy {

    public static final String ACTION_TYPE = "AGING_STOCK_BUNDLE";

    private final int agingThresholdDays;

    public PcBuilderBundleActionStrategy() {
        this(90);
    }

    @Autowired
    public PcBuilderBundleActionStrategy(
            @Value("${app.pcbuilder.insights.aging-threshold-days:90}") int agingThresholdDays
    ) {
        this.agingThresholdDays = agingThresholdDays;
    }

    @Override
    public int getDefaultWindowDays() {
        return agingThresholdDays;
    }

    @Override
    public List<InventoryAction> evaluateCriticalLots(
            List<StockLotSnapshot> lots,
            List<StockItemSnapshot> items,
            List<RecipeLine> recipes,
            List<ProductDemand> demand,
            LocalDate targetDate,
            int effectiveWindowDays
    ) {
        if (lots == null || lots.isEmpty()) {
            return List.of();
        }

        int thresholdDays = effectiveWindowDays > 0 ? effectiveWindowDays : agingThresholdDays;

        Map<Long, ProductDemand> demandByProduct = demand == null ? Map.of() : demand.stream()
                .collect(Collectors.toMap(ProductDemand::productId, Function.identity(), (a, _) -> a));

        Map<Long, List<Long>> productsByItem = recipes == null ? Map.of() : recipes.stream()
                .collect(Collectors.groupingBy(
                        RecipeLine::stockItemId,
                        Collectors.mapping(RecipeLine::productId, Collectors.toList())
                ));

        Comparator<StockLotSnapshot> lotOrder = Comparator
                .comparing(StockLotSnapshot::receivedAt)
                .thenComparing(Comparator.comparingInt(StockLotSnapshot::quantity).reversed())
                .thenComparing(StockLotSnapshot::lotId);

        Comparator<ProductDemand> productOrder = Comparator
                .comparingInt(ProductDemand::predictedQuantity).reversed()
                .thenComparing(ProductDemand::unitPrice, Comparator.reverseOrder())
                .thenComparing(ProductDemand::productId);

        String reason = "Lote retido em estoque há mais de " + thresholdDays + " dias";

        return lots.stream()
                .filter(Objects::nonNull)
                .filter(lot -> lot.quantity() > 0)
                .filter(lot -> lot.receivedAt() != null)
                .filter(lot -> ChronoUnit.DAYS.between(lot.receivedAt().toLocalDate(), targetDate) > thresholdDays)
                .sorted(lotOrder)
                .map(lot -> {
                    List<SuggestedProduct> suggested = productsByItem.getOrDefault(lot.stockItemId(), List.of()).stream()
                            .distinct()
                            .map(demandByProduct::get)
                            .filter(Objects::nonNull)
                            .sorted(productOrder)
                            .map(product -> new SuggestedProduct(
                                    product.productId(),
                                    product.productName(),
                                    product.predictedQuantity()
                            ))
                            .toList();

                    return new InventoryAction(
                            ACTION_TYPE,
                            reason,
                            lot.stockItemId(),
                            lot.lotId(),
                            lot.expiresAt(),
                            lot.receivedAt(),
                            lot.quantity(),
                            suggested
                    );
                })
                .toList();
    }
}
