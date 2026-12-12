package bti.pds.dinner.sales.domain;

import org.junit.jupiter.api.Test;
import org.springframework.stereotype.Component;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

class PharmaSaleConsumptionStrategyTest {

    private final PharmaSaleConsumptionStrategy strategy = new PharmaSaleConsumptionStrategy();

    @Test
    void isRegisteredAsSpringComponent() {
        assertTrue(PharmaSaleConsumptionStrategy.class.isAnnotationPresent(Component.class));
    }

    @Test
    void allowsCancellationOnlyWhenPending() {
        assertTrue(strategy.canBeCancelled(SaleStatus.PENDENTE));
        assertFalse(strategy.canBeCancelled(SaleStatus.EM_PREPARO));
        assertFalse(strategy.canBeCancelled(SaleStatus.EM_ROTA));
        assertFalse(strategy.canBeCancelled(SaleStatus.ENTREGUE));
        assertFalse(strategy.canBeCancelled(SaleStatus.CANCELADA));
    }

    @Test
    void restoresStockOnlyWhenPending() {
        assertTrue(strategy.shouldRestoreOnCancellation(SaleStatus.PENDENTE));
        assertFalse(strategy.shouldRestoreOnCancellation(SaleStatus.EM_PREPARO));
        assertFalse(strategy.shouldRestoreOnCancellation(SaleStatus.EM_ROTA));
        assertFalse(strategy.shouldRestoreOnCancellation(SaleStatus.ENTREGUE));
        assertFalse(strategy.shouldRestoreOnCancellation(SaleStatus.CANCELADA));
    }

    @Test
    void appliesFivePercentTechnicalCompoundingLossFactor() {
        assertEquals(0.05, strategy.getProductionLossFactor());
    }
}
