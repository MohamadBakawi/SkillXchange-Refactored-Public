import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:workxchange/core/api_keys.dart'; 

/// A service to centralize all interactions with external AI and transcription APIs.
/// This class handles the construction of HTTP requests, authentication headers,
/// and the parsing of responses from services like OpenAI, Deepgram, and the resume analysis backend.
class AIService {
  // Define API endpoints as constants for easy management.
  static const String _openAIEndpoint = "https://api.openai.com/v1/chat/completions";
  static const String _deepgramApiEndpoint = "https://api.deepgram.com/v1/listen?model=nova-2&smart_format=true";
  // IMPORTANT: Replace with your actual deployed Flask URL
  static const String _flaskApiUrl = 'https://johnathyboi-resume.hf.space/analyze-resume';

  /// Sends a natural language query to the OpenAI API to get structured search filters.
  ///
  /// [query] The user's natural language input (e.g., "find flutter developer").
  /// [isSearchingUsers] A flag to tell the AI to tailor the JSON for a user or job search.
  /// Returns a `Map<String, dynamic>` representing the parsed JSON response.
  Future<Map<String, dynamic>> getFiltersFromQuery(String query, bool isSearchingUsers) async {
    if (ApiKeys.openAI.isEmpty) {
      throw Exception("OpenAI API Key is not configured. Please add it to your build environment.");
    }

    // --- FIX: Simplified and clarified JSON structure ---
    String desiredJsonStructure = """
    {
      "jobTitle": "string | null",
      "skills": "array of strings",
      "experience": "string ('N year' or 'N years') | null",
      "minRate": "integer | null",
      "employmentType": "string ('One time', 'Contract', 'Part time', 'Full time') | null",
      "eduReq": "string ('None', 'Trades', 'Bachelor\\'s', 'Masters', 'Ph.d') | null",
      "userName": "string | null",
      "userProfession": "string | null",
      "description": "string (A short summary if provided) | null",
      "deadline": "string (DD/MM/YYYY format if found) | null",
      "teamsize": "integer | null",
      "responsibilities": "array of strings",
      "benefits": "array of strings",
      "requirements": "array of strings"
    }
    """;

    // --- FIX: Rewritten and improved system prompt ---
    String systemPrompt = """
    You are an intelligent assistant that extracts structured data from a user's query and formats it as JSON.
    Analyze the user's text. You must return *only* a valid JSON object matching the structure below. Do not include any text, explanations, or markdown.
    
    JSON Structure:
    $desiredJsonStructure

    Follow these rules with extreme precision:

    1.  **skills (CRITICAL):**
        - This MUST be a JSON array of strings.
        - Extract ALL technical skills, programming languages, frameworks, and software mentioned.
        - Example Query: "skilled in react native and xml" -> "skills": ["react native", "xml"]
        - If no skills are mentioned, you MUST return an empty array: [].

    2.  **minRate (CRITICAL):**
        - The value MUST be a JSON integer, not a string.
        - Remove all currency symbols (like \$), commas (,), and text (like 'k' or 'per year').
        - If the user provides a range like '50k-60k', use the lower value.
        - Examples: "pays 50k" -> 50000. "unpaid internship" -> 0.
        - If no salary or rate is mentioned, the value MUST be null.

    3.  **experience:**
        - Format the value as 'N year' or 'N years' (e.g., '1 year', '5 years').
        - If not found, use null.
        
    4.  **Array Fields (skills, responsibilities, benefits, requirements):**
        - These fields must be a JSON array of strings.
        - If no items for a specific array are found, return an empty array for it (e.g., "benefits": []).

    5.  **Unspecified Fields:**
        - If a value for any non-array field is not found, its value in the JSON MUST be null.
    """;
    // --- END OF FIX ---

    final body = jsonEncode({
      "model": "gpt-3.5-turbo",
      "messages": [
        {"role": "system", "content": systemPrompt},
        {"role": "user", "content": query}
      ],
      "temperature": 0.1, // Lower temperature for more predictable, structured output
      "response_format": {"type": "json_object"} // Enforce JSON output
    });

    try {
      final response = await http.post(
        Uri.parse(_openAIEndpoint),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${ApiKeys.openAI}'
        },
        body: body,
      );

      if (response.statusCode == 200) {
        final responseBody = jsonDecode(utf8.decode(response.bodyBytes));
        final messageContent = responseBody['choices'][0]['message']['content'];
        debugPrint("AI Service Raw JSON Response: $messageContent");

        try {
          return jsonDecode(messageContent) as Map<String, dynamic>;
        } catch (e) {
          debugPrint("Error parsing AI JSON response: $e\nRaw Content: $messageContent");
          throw Exception('AI returned data in an unexpected format.');
        }
      } else {
        debugPrint("OpenAI API Error: ${response.statusCode}\nResponse Body: ${response.body}");
        throw Exception('OpenAI request failed: ${response.statusCode} - ${response.body}');
      }
    } catch (e) {
      debugPrint("AI Service Error (getFiltersFromQuery): $e");
      rethrow; 
    }
  }


  /// Sends audio data (as bytes) to the Deepgram API for transcription.
  ///
  /// [audioBytes] The raw byte data of the audio file (e.g., .m4a).
  /// Returns the transcribed text as a `String`.
  Future<String> transcribeAudio(Uint8List audioBytes) async {
    if (ApiKeys.deepgram.isEmpty) {
      throw Exception("Deepgram API Key is not configured. Please add it to your build environment.");
    }

    try {
      final request = http.Request('POST', Uri.parse(_deepgramApiEndpoint))
        ..headers.addAll({
          'Authorization': 'Token ${ApiKeys.deepgram}',
          'Content-Type': 'audio/m4a', // Specify the audio format
        })
        ..bodyBytes = audioBytes;

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final responseBody = json.decode(response.body);
        // Navigate the Deepgram JSON structure to find the transcript.
        return responseBody['results']['channels'][0]['alternatives'][0]['transcript'] ?? '';
      } else {
        throw Exception('Deepgram request failed: ${response.statusCode} ${response.body}');
      }
    } catch (e) {
      debugPrint("AI Service Error (Deepgram): $e");
      rethrow;
    }
  }

  /// Sends a resume (as PDF bytes) and a list of required skills to the Flask backend for analysis.
  ///
  /// [pdfBytes] The raw byte data of the user's resume.
  /// [pdfFilename] The name of the file.
  /// [requiredSkills] A list of skills from the job posting to compare against.
  /// Returns a `double?` representing the calculated fit score, or null on failure.
  Future<double?> analyzeResume({
    required Uint8List pdfBytes,
    required String pdfFilename,
    required List<String> requiredSkills,
  }) async {
    try {
      var request = http.MultipartRequest('POST', Uri.parse(_flaskApiUrl));

      // Add the required skills as a JSON-encoded string field.
      request.fields['poster_skills'] = jsonEncode(requiredSkills);

      // Add the resume file as a multipart file.
      request.files.add(http.MultipartFile.fromBytes(
        'file', // This field name must match what the Flask backend expects.
        pdfBytes,
        filename: pdfFilename,
        contentType: MediaType('application', 'pdf'),
      ));

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final result = jsonDecode(response.body);
        if (result['success'] == true && result['fit_score'] != null) {
          // Safely cast the score to a double.
          return (result['fit_score'] as num).toDouble();
        } else {
          // The request succeeded, but the Flask app reported an error in processing.
          debugPrint("Flask analysis failed (server-side): ${result['error']}");
          return null;
        }
      } else {
        throw Exception('Flask analysis request failed: ${response.statusCode} ${response.body}');
      }
    } catch (e) {
      debugPrint("AI Service Error (Flask Resume Analysis): $e");
      rethrow;
    }
  }
}