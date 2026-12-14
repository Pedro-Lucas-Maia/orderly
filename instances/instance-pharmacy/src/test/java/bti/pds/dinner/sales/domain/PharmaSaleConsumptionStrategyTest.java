package bti.pds.dinner.sales.domain;

import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

class PharmaSaleConsumptionStrategyTest {

    @Test
    void allowsCancellationAndRestorationOnlyWhenPendingWithDefaultLossFactor() {
        PharmaSaleConsumptionStrategy strategy = new PharmaSaleConsumptionStrategy();

        assertTrue(strategy.canBeCancelled(SaleStatus.PENDENTE));
        assertFalse(strategy.canBeCancelled(SaleStatus.EM_PREPARO));
        assertTrue(strategy.shouldRestoreOnCancellation(SaleStatus.PENDENTE));
        assertFalse(strategy.shouldRestoreOnCancellation(SaleStatus.EM_PREPARO));
        assertEquals(0.05, strategy.getProductionLossFactor(), 1e-9);
    }

    @Test
    void respectsConfiguredProductionLossFactor() {
        PharmaSaleConsumptionStrategy strategy = new PharmaSaleConsumptionStrategy(0.08);

        assertEquals(0.08, strategy.getProductionLossFactor(), 1e-9);
        assertThrows(IllegalArgumentException.class, () -> new PharmaSaleConsumptionStrategy(-0.01));
    }
}
