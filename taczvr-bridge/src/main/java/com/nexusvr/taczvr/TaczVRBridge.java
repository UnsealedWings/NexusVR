package com.nexusvr.taczvr;

import com.tacz.guns.api.item.IGun;
import net.minecraft.world.item.ItemStack;
import net.neoforged.api.distmarker.Dist;
import net.neoforged.bus.api.EventPriority;
import net.neoforged.bus.api.SubscribeEvent;
import net.neoforged.fml.common.EventBusSubscriber;
import net.neoforged.neoforge.client.event.RenderHandEvent;
import org.vivecraft.api.client.VRRenderingAPI;

/**
 * Bridges TACZ (Timeless and Classics Zero) first-person gun rendering
 * into Vivecraft VR hand tracking.
 *
 * TACZ renders its guns through vanilla {@code ItemInHandRenderer} (via its
 * {@code KeepingItemRenderer} interface) and cancels the per-hand
 * {@code RenderHandEvent} to draw the gun itself. Vivecraft normally positions
 * held items at the VR controller through its own mixin, but that mixin never
 * sees TACZ's custom render path.
 *
 * We hook the same {@code RenderHandEvent} at a higher priority so we run
 * BEFORE TACZ's handler, and, for any gun, tell Vivecraft to position the
 * pose stack at the VR hand (body-hand position + controller rotation).
 */
@EventBusSubscriber(modid = TaczVRBridge.MOD_ID, value = Dist.CLIENT)
public class TaczVRBridge {
    public static final String MOD_ID = "taczvr";

    @SubscribeEvent(priority = EventPriority.HIGH)
    public static void onRenderHand(RenderHandEvent event) {
        VRRenderingAPI api = VRRenderingAPI.instance();
        // Only reposition in VR; leave flatscreen rendering untouched.
        if (api.isVanillaRenderPass()) {
            return;
        }
        ItemStack stack = event.getItemStack();
        if (stack.getItem() instanceof IGun) {
            // Attach the gun to the VR hand and inherit the controller rotation.
            api.setupRenderingAtHand(event.getHand(), event.getPoseStack());
        }
    }
}
