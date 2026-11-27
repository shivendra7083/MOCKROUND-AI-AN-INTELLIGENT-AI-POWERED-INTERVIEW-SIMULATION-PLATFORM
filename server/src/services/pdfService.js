/**
 * PDF Service
 * Extracts text from PDF files
 */

const pdf = require('pdf-parse');
const fs = require('fs').promises;

class PdfService {
    /**
     * Extract text from PDF buffer
     * @param {Buffer} buffer - PDF file buffer
     * @returns {Promise<string>} - Extracted text
     */
    async extractText(buffer) {
        try {
            // pdf-parse v1.x - simple function call
            const data = await pdf(buffer);
            const text = data.text ? data.text.trim() : '';

            console.log(`[PdfService] Extracted ${text.length} characters`);

            // If text is too short, arguably it's a scanned PDF or empty
            if (text.length < 50) {
                console.warn('[PdfService] Warning: Extracted text is very short or empty. Might be scanned PDF.');
                // Return empty string instead of throwing, to ensure interview can still start
                return '';
            }

            return text;
        } catch (error) {
            console.error('[PdfService] Error extracting text:', error.message);
            // Return empty string on error to allow fallback to basic generation
            return '';
        }
    }

    /**
     * Trim text to most relevant parts (first 3000 chars focusing on key sections)
     * @param {string} text - Full extracted text
     * @param {string} type - 'resume' or 'jd'
     * @returns {string} - Trimmed text
     */
    trimText(text, type = 'jd') {
        if (text.length <= 3000) {
            return text;
        }

        // For JD: prioritize top sections (title, requirements, responsibilities)
        // For Resume: prioritize experience and skills sections
        // Simple approach: take first 3000 characters
        // TODO: Implement smarter section detection if needed
        return text.substring(0, 3000);
    }

    /**
     * Clean up uploaded file
     * @param {string} filePath - Path to file
     */
    async cleanup(filePath) {
        try {
            await fs.unlink(filePath);
            console.log(`[PdfService] Cleaned up file: ${filePath}`);
        } catch (error) {
            console.error(`[PdfService] Cleanup error: ${error.message}`);
        }
    }
}

module.exports = new PdfService();
