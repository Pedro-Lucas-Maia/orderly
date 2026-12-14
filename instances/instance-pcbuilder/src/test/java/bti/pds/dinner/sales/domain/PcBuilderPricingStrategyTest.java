package bti.pds.dinner.sales.domain;

import bti.pds.dinner.sales.domain.exception.OutOfDeliveryAreaException;
import org.junit.jupiter.api.Test;

import java.math.BigDecimal;
import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;

class PcBuilderPricingStrategyTest {

    private final PcBuilderPricingStrategy strategy = new PcBuilderPricingStrategy();

    @Test
    void calculatesDedicatedFleetFreightForGrandeNatal() {
        assertEquals(new BigDecimal("35.00"), strategy.calculateDeliveryFee(address("Natal", "59064-900"), List.of()));
        assertEquals(new BigDecimal("35.00"), strategy.calculateDeliveryFee(address("  pArNaMiRiM ", "59.150-000"), List.of()));
        assertEquals(new BigDecimal("35.00"), strategy.calculateDeliveryFee(address("São Gonçalo do Amarante", "59290-000"), List.of()));
        assertEquals(new BigDecimal("35.00"), strategy.calculateDeliveryFee(address("Macaíba", "59280-000"), List.of()));
    }

    @Test
    void calculatesNortheastCarrierFreight() {
        assertEquals(new BigDecimal("85.00"), strategy.calculateDeliveryFee(address("Mossoró", "59600-000"), List.of()));
        assertEquals(new BigDecimal("85.00"), strategy.calculateDeliveryFee(address("Recife", "50030230"), List.of()));
        assertEquals(new BigDecimal("85.00"), strategy.calculateDeliveryFee(address("Salvador", "40020-000"), List.of()));
    }

    @Test
    void calculatesNationalFreightByZipCodeRegion() {
        assertEquals(new BigDecimal("130.00"), strategy.calculateDeliveryFee(address("São Paulo", "01310-100"), List.of()));
        assertEquals(new BigDecimal("160.00"), strategy.calculateDeliveryFee(address("Brasília", "70040-010"), List.of()));
        assertEquals(new BigDecimal("175.00"), strategy.calculateDeliveryFee(address("Curitiba", "80010-010"), List.of()));
    }

    @Test
    void rejectsInvalidZipCodeOrIncompleteAddress() {
        assertThrows(OutOfDeliveryAreaException.class, () -> strategy.calculateDeliveryFee(null, List.of()));
        assertThrows(OutOfDeliveryAreaException.class, () -> strategy.calculateDeliveryFee(address("Natal", null), List.of()));
        assertThrows(OutOfDeliveryAreaException.class, () -> strategy.calculateDeliveryFee(address("Natal", "12345"), List.of()));
        assertThrows(OutOfDeliveryAreaException.class, () -> strategy.calculateDeliveryFee(address("Natal", "5906A-900"), List.of()));
        assertThrows(OutOfDeliveryAreaException.class, () -> strategy.calculateDeliveryFee(address("   ", "59064-900"), List.of()));
    }

    @Test
    void calculatesCompleteOrderTotalWithPartsAssemblyInsuranceAndFreight() {
        List<SaleItem> items = List.of(new SaleItem(1L, 1, new BigDecimal("10000.00")));

        BigDecimal total = strategy.calculateOrderTotal(null, items, new BigDecimal("130.00"));

        assertEquals(new BigDecimal("10530.00"), total);
    }

    @Test
    void calculatesOrderTotalForMultipleMachinesWithHalfUpRounding() {
        List<SaleItem> items = List.of(new SaleItem(1L, 2, new BigDecimal("7499.90")));

        BigDecimal total = strategy.calculateOrderTotal(null, items, new BigDecimal("130.00"));

        assertEquals(new BigDecimal("15854.80"), total);
        assertEquals(2, total.scale());
    }

    @Test
    void handlesEmptyItemsAndNullDeliveryFee() {
        assertEquals(BigDecimal.ZERO, strategy.calculateOrderTotal(null, List.of(), new BigDecimal("130.00")));
        assertEquals(BigDecimal.ZERO, strategy.calculateOrderTotal(null, null, new BigDecimal("130.00")));

        List<SaleItem> items = List.of(new SaleItem(1L, 1, new BigDecimal("10000.00")));
        assertEquals(new BigDecimal("10400.00"), strategy.calculateOrderTotal(null, items, null));
    }

    private static Address address(String city, String zipCode) {
        return Address.builder()
                .street("Av. Engenheiro Roberto Freire")
                .number("100")
                .neighborhood("Capim Macio")
                .city(city)
                .zipCode(zipCode)
                .build();
    }
}
