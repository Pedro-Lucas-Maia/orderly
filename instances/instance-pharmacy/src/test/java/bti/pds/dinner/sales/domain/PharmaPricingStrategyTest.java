package bti.pds.dinner.sales.domain;

import bti.pds.dinner.sales.domain.exception.OutOfDeliveryAreaException;
import org.junit.jupiter.api.Test;

import java.math.BigDecimal;
import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;

class PharmaPricingStrategyTest {

    private final PharmaPricingStrategy strategy = new PharmaPricingStrategy();

    @Test
    void calculatesOrderTotalWithCompoundingFeeAndDeliveryFee() {
        List<SaleItem> items = List.of(
                new SaleItem(1L, 2, new BigDecimal("30.00")),
                new SaleItem(2L, 1, new BigDecimal("45.00"))
        );

        // Items = 105.00, compounding fee = 2 * 12.00 = 24.00, delivery = 13.00 -> 142.00
        BigDecimal total = strategy.calculateOrderTotal(null, items, new BigDecimal("13.00"));

        assertEquals(new BigDecimal("142.00"), total);
    }

    @Test
    void calculatesOrderTotalWhenDeliveryFeeIsNull() {
        List<SaleItem> items = List.of(
                new SaleItem(1L, 1, new BigDecimal("50.00"))
        );

        BigDecimal total = strategy.calculateOrderTotal(null, items, null);

        assertEquals(new BigDecimal("62.00"), total);
    }

    @Test
    void calculatesDeliveryFeeWithThermalSurchargeByNeighborhood() {
        assertEquals(new BigDecimal("13.00"), strategy.calculateDeliveryFee(address("Natal", "Ponta Negra")));
        assertEquals(new BigDecimal("15.50"), strategy.calculateDeliveryFee(address("Natal", "Tirol")));
        assertEquals(new BigDecimal("18.00"), strategy.calculateDeliveryFee(address("Natal", "Alecrim")));
        assertEquals(new BigDecimal("23.00"), strategy.calculateDeliveryFee(address("Natal", "Zona Norte")));
        assertEquals(new BigDecimal("18.00"), strategy.calculateDeliveryFee(address("Natal", "Bairro Desconhecido")));
    }

    @Test
    void throwsWhenCityIsNullOrOutsideNatal() {
        assertThrows(OutOfDeliveryAreaException.class, () -> strategy.calculateDeliveryFee(address(null, "Tirol")));
        assertThrows(OutOfDeliveryAreaException.class, () -> strategy.calculateDeliveryFee(address("Parnamirim", "Centro")));
    }

    private static Address address(String city, String neighborhood) {
        return Address.builder()
                .city(city)
                .neighborhood(neighborhood)
                .street("Rua Teste")
                .number("10")
                .zipCode("59000-000")
                .build();
    }
}
