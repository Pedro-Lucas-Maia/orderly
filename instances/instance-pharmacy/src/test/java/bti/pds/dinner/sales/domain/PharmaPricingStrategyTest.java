package bti.pds.dinner.sales.domain;

import bti.pds.dinner.sales.domain.exception.OutOfDeliveryAreaException;
import org.junit.jupiter.api.Test;

import java.math.BigDecimal;
import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;

class PharmaPricingStrategyTest {

    @Test
    void usesDefaultCompoundingFeeAndThermalShippingSurcharge() {
        PharmaPricingStrategy strategy = new PharmaPricingStrategy();
        List<SaleItem> items = List.of(
                new SaleItem(1L, 2, new BigDecimal("50.00")),
                new SaleItem(2L, 1, new BigDecimal("30.00"))
        );
        Address address = Address.builder().city("Natal").neighborhood("Tirol").build();

        BigDecimal deliveryFee = strategy.calculateDeliveryFee(address, items);
        BigDecimal total = strategy.calculateOrderTotal(null, items, deliveryFee);

        assertEquals(new BigDecimal("15.50"), deliveryFee); // 7.50 + 8.00
        assertEquals(new BigDecimal("169.50"), total);     // 130.00 + (2 * 12.00) + 15.50
    }

    @Test
    void respectsConfiguredCompoundingFeeAndThermalShippingSurcharge() {
        PharmaPricingStrategy strategy = new PharmaPricingStrategy(new BigDecimal("20.00"), new BigDecimal("12.00"));
        List<SaleItem> items = List.of(new SaleItem(1L, 1, new BigDecimal("40.00")));
        Address address = Address.builder().city("Natal").neighborhood("Ponta Negra").build();

        BigDecimal deliveryFee = strategy.calculateDeliveryFee(address, items);
        BigDecimal total = strategy.calculateOrderTotal(null, items, deliveryFee);

        assertEquals(new BigDecimal("17.00"), deliveryFee); // 5.00 + 12.00
        assertEquals(new BigDecimal("77.00"), total);      // 40.00 + 20.00 + 17.00
    }

    @Test
    void rejectsDeliveryOutsideNatal() {
        PharmaPricingStrategy strategy = new PharmaPricingStrategy();
        Address address = Address.builder().city("Parnamirim").neighborhood("Centro").build();

        assertThrows(OutOfDeliveryAreaException.class, () -> strategy.calculateDeliveryFee(address, List.of()));
    }
}
