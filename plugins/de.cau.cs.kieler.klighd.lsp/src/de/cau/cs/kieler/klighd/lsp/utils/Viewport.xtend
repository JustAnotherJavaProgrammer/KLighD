/*
 * KIELER - Kiel Integrated Environment for Layout Eclipse RichClient
 *
 * http://rtsys.informatik.uni-kiel.de/kieler
 * 
 * Copyright ${year} by
 * + Kiel University
 *   + Department of Computer Science
 *     + Real-Time and Embedded Systems Group
 * 
 * This code is provided under the terms of the Eclipse Public License (EPL).
 */
package de.cau.cs.kieler.klighd.lsp.utils

import de.cau.cs.kieler.klighd.lsp.utils.Rectangle
import com.google.gson.annotations.SerializedName

/**
 * Represents the viewport of the client
 * All coordinates and size values represent coordinates within the diagram.
 * The zoom-level has already been applied to those values and is serves
 * as an auxiliary information.
 */
class Viewport extends Rectangle {
    
    @SerializedName(value="zoom", alternate=#["zoomLevel"]) double zoomLevel;
    
    new(double x, double y, double width, double height, double zoomLevel) {
        super(x, y, width, height)
        this.zoomLevel = zoomLevel;
    }
    
    def getZoom() {
        return zoomLevel;
    }
    
}