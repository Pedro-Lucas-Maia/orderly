package bti.pds.dinner.insights.domain;

import java.time.LocalDate;
import java.util.List;

public interface CriticalLotActionStrategy {

    int getDefaultWindowDays();

    List<InventoryAction> evaluateCriticalLots(
            List<StockLotSnapshot> lots,
            List<StockItemSnapshot> items,
            List<RecipeLine> recipes,
            List<ProductDemand> demand,
            LocalDate targetDate,
            int effectiveWindowDays
    );
}
