package bti.pds.dinner.sales.domain;

import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

class PcBuilderSaleConsumptionStrategyTest {

    private final PcBuilderSaleConsumptionStrategy strategy = new PcBuilderSaleConsumptionStrategy();

    @Test
    void allowsCancellationAndRestorationWhenPending() {
        assertTrue(strategy.canBeCancelled(SaleStatus.PENDENTE));
        assertTrue(strategy.shouldRestoreOnCancellation(SaleStatus.PENDENTE));
    }

    @Test
    void allowsCancellationAndRestorationDuringBenchAssembly() {
        assertTrue(strategy.canBeCancelled(SaleStatus.EM_PREPARO));
        assertTrue(strategy.shouldRestoreOnCancellation(SaleStatus.EM_PREPARO));
    }

    @Test
    void blocksCancellationAndRestorationAfterDispatchOrCompletion() {
        assertFalse(strategy.canBeCancelled(SaleStatus.EM_ROTA));
        assertFalse(strategy.shouldRestoreOnCancellation(SaleStatus.EM_ROTA));

        assertFalse(strategy.canBeCancelled(SaleStatus.ENTREGUE));
        assertFalse(strategy.shouldRestoreOnCancellation(SaleStatus.ENTREGUE));

        assertFalse(strategy.canBeCancelled(SaleStatus.CANCELADA));
        assertFalse(strategy.shouldRestoreOnCancellation(SaleStatus.CANCELADA));
    }

    @Test
    void returnsZeroProductionLossFactor() {
        assertEquals(0.0, strategy.getProductionLossFactor());
    }
}
