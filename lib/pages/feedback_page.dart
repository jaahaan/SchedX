// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:flutter/material.dart';

// class FeedbackPage extends StatefulWidget {
//   const FeedbackPage({super.key});

//   @override
//   State<FeedbackPage> createState() => _FeedbackPageState();
// }

// class _FeedbackPageState extends State<FeedbackPage> {
//   final TextEditingController feedbackController = TextEditingController();

//   bool isLoading = false;

//   Future<void> submitFeedback() async {
//     final message = feedbackController.text.trim();

//     if (message.isEmpty) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(content: Text('Please write your feedback')),
//       );
//       return;
//     }

//     setState(() {
//       isLoading = true;
//     });

//     try {
//       await FirebaseFirestore.instance.collection('feedback').add({
//         'message': message,
//         'createdAt': FieldValue.serverTimestamp(),
//       });

//       feedbackController.clear();

//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(content: Text('Thank you for your feedback!')),
//       );
//     } catch (e) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(content: Text('Failed to submit feedback')),
//       );
//     } finally {
//       feedbackController.clear();

//       setState(() {
//         isLoading = false;
//       });
//     }
//   }

//   @override
//   void dispose() {
//     feedbackController.dispose();
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(title: const Text('Feedback')),
//       body: Column(
//         children: [
//           Padding(
//             padding: const EdgeInsets.all(8.0),
//             child: SizedBox(
//               width: double.infinity,
//               child: Card(
//                 child: Padding(
//                   padding: const EdgeInsets.all(20),
//                   child: Column(
//                     mainAxisAlignment: MainAxisAlignment.center,
//                     children: [
//                       TextField(
//                         controller: feedbackController,
//                         maxLines: 5,
//                         decoration: const InputDecoration(
//                           hintText: 'Share your feedback...',
//                           border: OutlineInputBorder(),
//                         ),
//                       ),

//                       const SizedBox(height: 20),

//                       SizedBox(
//                         width: double.infinity,
//                         child: ElevatedButton(
//                           onPressed: isLoading ? null : submitFeedback,
//                           child:
//                               isLoading
//                                   ? const SizedBox(
//                                     height: 20,
//                                     width: 20,
//                                     child: CircularProgressIndicator(),
//                                   )
//                                   : const Text('Submit Feedback'),
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }
