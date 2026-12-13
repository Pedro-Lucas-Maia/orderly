package bti.pds.dinner.insights.domain;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import java.time.LocalDate;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.function.Function;
import java.util.stream.Collectors;

@Component
public class BurgerCriticalLotActionStrategy implements CriticalLotActionStrategy {

    private final int defaultExpiryWindowDays;

    public BurgerCriticalLotActionStrategy() {
        this(3);
    }

    @Autowired
    public BurgerCriticalLotActionStrategy(@Value("${app.insights.expiry-window-days:3}") int defaultExpiryWindowDays) {
        this.defaultExpiryWindowDays = defaultExpiryWindowDays;
    }

    @Override
    public int getDefaultWindowDays() {
        return defaultExpiryWindowDays;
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
        LocalDate deadline = targetDate.plusDays(effectiveWindowDays);
        Map<Long, ProductDemand> demandByProduct = demand.stream()
                .collect(Collectors.toMap(ProductDemand::productId, Function.identity()));
        Map<Long, List<Long>> productsByItem = recipes.stream()
                .collect(Collectors.groupingBy(
                        RecipeLine::stockItemId,
                        Collectors.mapping(RecipeLine::productId, Collectors.toList())
                ));

        List<InventoryAction> actions = new ArrayList<>();

        lots.stream()
                .filter(lot -> lot.quantity() > 0)
                .filter(lot -> lot.expiresAt() != null)
                .filter(lot -> !lot.expiresAt().isAfter(deadline))
                .sorted(Comparator.comparing(StockLotSnapshot::expiresAt).thenComparing(StockLotSnapshot::lotId))
                .forEach(lot -> {
                    List<SuggestedProduct> suggested = productsByItem.getOrDefault(lot.stockItemId(), List.of()).stream()
                            .map(demandByProduct::get)
                            .filter(Objects::nonNull)
                            .sorted(Comparator
                                    .comparingInt(ProductDemand::predictedQuantity).reversed()
                                    .thenComparing(ProductDemand::unitPrice, Comparator.reverseOrder())
                                    .thenComparing(ProductDemand::productId))
                            .map(product -> new SuggestedProduct(
                                    product.productId(),
                                    product.productName(),
                                    product.predictedQuantity()
                            ))
                            .toList();

                    actions.add(new InventoryAction(
                            "EXPIRY_PROMOTION",
                            "Lote próximo ao vencimento",
                            lot.stockItemId(),
                            lot.lotId(),
                            lot.expiresAt(),
                            lot.receivedAt(),
                            lot.quantity(),
                            suggested
                    ));
                });

        return actions;
    }
}
