package bti.pds.dinner.insights.domain;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import java.time.LocalDate;
import java.util.Comparator;
import java.util.List;
import java.util.Objects;


@Component
public class PharmaQuarantineActionStrategy implements CriticalLotActionStrategy {

    public static final String ACTION_TYPE = "SANITARY_QUARANTINE";

    private final int defaultQuarantineWindowDays;

    public PharmaQuarantineActionStrategy() {
        this(30);
    }

    @Autowired
    public PharmaQuarantineActionStrategy(
            @Value("${app.pharma.insights.quarantine-window-days:30}") int defaultQuarantineWindowDays
    ) {
        this.defaultQuarantineWindowDays = defaultQuarantineWindowDays;
    }

    @Override
    public int getDefaultWindowDays() {
        return defaultQuarantineWindowDays;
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
        Objects.requireNonNull(targetDate, "Target date is required");
        if (lots == null || lots.isEmpty()) {
            return List.of();
        }

        int windowDays = effectiveWindowDays >= 0 ? effectiveWindowDays : defaultQuarantineWindowDays;
        LocalDate deadline = targetDate.plusDays(windowDays);

        return lots.stream()
                .filter(Objects::nonNull)
                .filter(lot -> lot.quantity() > 0)
                .filter(lot -> lot.expiresAt() != null)
                .filter(lot -> !lot.expiresAt().isAfter(deadline))
                .sorted(Comparator
                        .comparing(StockLotSnapshot::expiresAt)
                        .thenComparing(StockLotSnapshot::lotId))
                .map(lot -> new InventoryAction(
                        ACTION_TYPE,
                        buildReason(lot.expiresAt(), targetDate, windowDays),
                        lot.stockItemId(),
                        lot.lotId(),
                        lot.expiresAt(),
                        lot.receivedAt(),
                        lot.quantity(),
                        List.of()
                ))
                .toList();
    }

    private static String buildReason(LocalDate expiresAt, LocalDate targetDate, int windowDays) {
        if (expiresAt.isBefore(targetDate)) {
            return "Alerta de quarentena e descarte sanitário: lote vencido (proibida dispensação ou promoção)";
        }
        return "Alerta de quarentena e descarte sanitário: lote dentro da margem crítica de "
                + windowDays + " dias para vencimento (proibida dispensação ou promoção)";
    }
}
