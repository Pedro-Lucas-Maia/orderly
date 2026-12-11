package bti.pds.dinner.insights.domain;

import org.springframework.stereotype.Component;

import java.time.LocalDate;
import java.util.Comparator;
import java.util.List;

@Component
public class PharmaQuarantineActionStrategy implements CriticalLotActionStrategy {

    private static final int EXPIRY_WINDOW_DAYS = 15;

    @Override
    public List<InventoryAction> evaluateExpiringLots(
            List<StockLotSnapshot> lots,
            List<StockItemSnapshot> items,
            List<RecipeLine> recipes,
            List<ProductDemand> demand,
            LocalDate targetDate
    ) {
        LocalDate deadline = targetDate.plusDays(EXPIRY_WINDOW_DAYS);

        return lots.stream()
                .filter(lot -> lot.quantity() > 0)
                .filter(lot -> !lot.expiresAt().isAfter(deadline))
                .sorted(Comparator.comparing(StockLotSnapshot::expiresAt).thenComparing(StockLotSnapshot::lotId))
                .map(lot -> (InventoryAction) new QuarantineAlert(
                        lot.stockItemId(),
                        lot.lotId(),
                        lot.expiresAt(),
                        lot.quantity(),
                        !lot.expiresAt().isAfter(targetDate),
                        "Segregar lote em área de quarentena e encaminhar para descarte sanitário."
                ))
                .toList();
    }
}