package bti.pds.dinner.sales.unitTests;

import bti.pds.dinner.sales.application.input.SaleItemInput;
import bti.pds.dinner.sales.application.service.CheckoutService;
import bti.pds.dinner.sales.domain.Address;
import bti.pds.dinner.sales.domain.OrderPricingStrategy;
import bti.pds.dinner.sales.domain.ProductRepository;
import bti.pds.dinner.sales.domain.RecipeItem;
import bti.pds.dinner.sales.domain.Sale;
import bti.pds.dinner.sales.domain.SaleAddressRepository;
import bti.pds.dinner.sales.domain.SaleItem;
import bti.pds.dinner.sales.domain.SaleShoppingCartRepository;
import org.junit.jupiter.api.Test;

import java.math.BigDecimal;
import java.util.List;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertEquals;

class CheckoutServiceTest {

    @Test
    void simulateFreightUsesCartItemsPricedByProductRepository() {
        UUID userId = UUID.randomUUID();
        UUID addressId = UUID.randomUUID();
        Address address = Address.builder().addressId(addressId).city("Natal").state("RN").build();

        SaleAddressRepository addresses = (id, user) -> address;
        SaleShoppingCartRepository carts = new SaleShoppingCartRepository() {
            @Override
            public List<SaleItemInput> getItems(String shoppingCartId) {
                assertEquals(userId.toString(), shoppingCartId);
                return List.of(new SaleItemInput(1L, 2), new SaleItemInput(2L, 1));
            }

            @Override
            public void clearItems(String shoppingCartId) {
            }
        };
        ProductRepository products = new ProductRepository() {
            @Override
            public BigDecimal getCurrentPrice(Long productId) {
                return productId == 1L ? new BigDecimal("100.00") : new BigDecimal("50.00");
            }

            @Override
            public List<RecipeItem> getRecipe(Long productId) {
                return List.of();
            }
        };
        RecordingPricingStrategy pricing = new RecordingPricingStrategy();

        CheckoutService service = new CheckoutService(addresses, carts, null, pricing, products);

        BigDecimal fee = service.simulateFreight(addressId, userId);

        assertEquals(new BigDecimal("7.50"), fee);
        assertEquals(address, pricing.address);
        assertEquals(2, pricing.items.size());
        assertEquals(new BigDecimal("100.00"), pricing.items.get(0).getUnitPrice());
        assertEquals(2, pricing.items.get(0).getQuantity());
        assertEquals(new BigDecimal("50.00"), pricing.items.get(1).getUnitPrice());
    }

    private static class RecordingPricingStrategy implements OrderPricingStrategy {
        private Address address;
        private List<SaleItem> items;

        @Override
        public BigDecimal calculateOrderTotal(Sale sale, List<SaleItem> items, BigDecimal baseDeliveryFee) {
            return baseDeliveryFee;
        }

        @Override
        public BigDecimal calculateDeliveryFee(Address address, List<SaleItem> items) {
            this.address = address;
            this.items = items;
            return new BigDecimal("7.50");
        }
    }
}
